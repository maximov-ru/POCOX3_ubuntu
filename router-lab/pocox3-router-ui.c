#define _GNU_SOURCE

#include <arpa/inet.h>
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>

#define LISTEN_ADDR "0.0.0.0"
#define LISTEN_PORT 8790
#define MAX_REQUEST_BYTES (256 * 1024)
#define MAX_FIELD_BYTES (64 * 1024)
#define MAX_COMMAND_BYTES (32 * 1024)
#define ROUTER_BASE "/home/phablet/.local/share/pocox3-router"
#define RULES_DIR ROUTER_BASE "/rules"
#define APPLY_SCRIPT ROUTER_BASE "/apply-routing-rules.sh"
#define STATUS_SCRIPT ROUTER_BASE "/status-routing-rules.sh"
#define DEFAULT_USER "admin"
#define DEFAULT_PASS "CHANGE_ME_ROUTER_UI_PASSWORD"
#define SESSION_COOKIE "pocox3_router_session"

struct sbuf {
    char *data;
    size_t len;
    size_t cap;
};

struct form {
    char *default_policy;
    char *direct_domains;
    char *vpn_domains;
    char *direct_ips;
    char *vpn_ips;
    char *action;
    char *username;
    char *password;
};

static char session_token[65];

static const char *auth_user(void) {
    const char *value = getenv("POCOX3_ROUTER_UI_USER");
    return value && value[0] ? value : DEFAULT_USER;
}

static const char *auth_pass(void) {
    const char *value = getenv("POCOX3_ROUTER_UI_PASSWORD");
    return value && value[0] ? value : DEFAULT_PASS;
}

static void die(const char *msg) {
    perror(msg);
    exit(1);
}

static void write_all(int fd, const char *buf, size_t len) {
    while (len > 0) {
        ssize_t written = write(fd, buf, len);
        if (written < 0) {
            if (errno == EINTR) {
                continue;
            }
            return;
        }
        buf += written;
        len -= (size_t)written;
    }
}

static void init_session_token(void) {
    unsigned char bytes[32];
    int fd = open("/dev/urandom", O_RDONLY | O_CLOEXEC);
    ssize_t got = -1;
    if (fd >= 0) {
        got = read(fd, bytes, sizeof(bytes));
        close(fd);
    }
    if (got != (ssize_t)sizeof(bytes)) {
        unsigned long seed = (unsigned long)time(NULL) ^ (unsigned long)getpid();
        for (size_t i = 0; i < sizeof(bytes); i++) {
            seed = seed * 1103515245u + 12345u;
            bytes[i] = (unsigned char)(seed >> 16);
        }
    }
    for (size_t i = 0; i < sizeof(bytes); i++) {
        snprintf(session_token + i * 2, 3, "%02x", bytes[i]);
    }
    session_token[64] = '\0';
}

static void sb_init(struct sbuf *b) {
    b->cap = 8192;
    b->len = 0;
    b->data = calloc(1, b->cap);
    if (!b->data) {
        die("calloc");
    }
}

static void sb_free(struct sbuf *b) {
    free(b->data);
    b->data = NULL;
    b->len = 0;
    b->cap = 0;
}

static void sb_reserve(struct sbuf *b, size_t add) {
    if (add > SIZE_MAX - b->len - 1) {
        exit(1);
    }
    size_t need = b->len + add + 1;
    if (need <= b->cap) {
        return;
    }
    while (b->cap < need) {
        b->cap *= 2;
    }
    char *next = realloc(b->data, b->cap);
    if (!next) {
        die("realloc");
    }
    b->data = next;
}

static void sb_appendn(struct sbuf *b, const char *s, size_t n) {
    sb_reserve(b, n);
    memcpy(b->data + b->len, s, n);
    b->len += n;
    b->data[b->len] = '\0';
}

static void sb_append(struct sbuf *b, const char *s) {
    sb_appendn(b, s, strlen(s));
}

static void sb_appendf(struct sbuf *b, const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    char *tmp = NULL;
    int n = vasprintf(&tmp, fmt, ap);
    va_end(ap);
    if (n < 0 || !tmp) {
        return;
    }
    sb_appendn(b, tmp, (size_t)n);
    free(tmp);
}

static void html_escape(struct sbuf *b, const char *s) {
    if (!s) {
        return;
    }
    for (; *s; s++) {
        switch (*s) {
            case '&': sb_append(b, "&amp;"); break;
            case '<': sb_append(b, "&lt;"); break;
            case '>': sb_append(b, "&gt;"); break;
            case '"': sb_append(b, "&quot;"); break;
            default: sb_appendn(b, s, 1); break;
        }
    }
}

static char *read_file_or_empty(const char *path) {
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        return strdup("");
    }

    struct sbuf b;
    sb_init(&b);
    char chunk[4096];
    for (;;) {
        ssize_t got = read(fd, chunk, sizeof(chunk));
        if (got < 0) {
            if (errno == EINTR) {
                continue;
            }
            break;
        }
        if (got == 0) {
            break;
        }
        if (b.len + (size_t)got > MAX_FIELD_BYTES) {
            break;
        }
        sb_appendn(&b, chunk, (size_t)got);
    }
    close(fd);
    return b.data;
}

static int copy_file(const char *src, const char *dst) {
    int in = open(src, O_RDONLY | O_CLOEXEC);
    if (in < 0) {
        return -1;
    }
    int out = open(dst, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (out < 0) {
        close(in);
        return -1;
    }
    char buf[4096];
    int rc = 0;
    for (;;) {
        ssize_t got = read(in, buf, sizeof(buf));
        if (got < 0) {
            if (errno == EINTR) {
                continue;
            }
            rc = -1;
            break;
        }
        if (got == 0) {
            break;
        }
        write_all(out, buf, (size_t)got);
    }
    close(out);
    close(in);
    return rc;
}

static void make_backup(struct sbuf *msg) {
    time_t now = time(NULL);
    struct tm tmv;
    localtime_r(&now, &tmv);

    char dir[512];
    snprintf(
        dir,
        sizeof(dir),
        RULES_DIR "/backups/%04d%02d%02d-%02d%02d%02d",
        tmv.tm_year + 1900,
        tmv.tm_mon + 1,
        tmv.tm_mday,
        tmv.tm_hour,
        tmv.tm_min,
        tmv.tm_sec
    );

    mkdir(RULES_DIR "/backups", 0755);
    if (mkdir(dir, 0755) < 0 && errno != EEXIST) {
        sb_appendf(msg, "backup: mkdir failed: %s\n", strerror(errno));
        return;
    }

    const char *files[] = {
        "default-policy.txt",
        "direct-domains.txt",
        "vpn-domains.txt",
        "direct-ips.txt",
        "vpn-ips.txt",
        NULL
    };
    for (int i = 0; files[i]; i++) {
        char src[512];
        char dst[1024];
        snprintf(src, sizeof(src), RULES_DIR "/%s", files[i]);
        snprintf(dst, sizeof(dst), "%s/%s", dir, files[i]);
        if (copy_file(src, dst) == 0) {
            continue;
        }
    }
    sb_appendf(msg, "backup: %s\n", dir);
}

static char *normalize_textarea(const char *in) {
    if (!in) {
        return strdup("");
    }
    struct sbuf b;
    sb_init(&b);
    bool last_was_cr = false;
    for (const char *p = in; *p; p++) {
        if (*p == '\r') {
            sb_append(&b, "\n");
            last_was_cr = true;
            continue;
        }
        if (*p == '\n') {
            if (!last_was_cr) {
                sb_append(&b, "\n");
            }
            last_was_cr = false;
            continue;
        }
        last_was_cr = false;
        sb_appendn(&b, p, 1);
    }
    if (b.len > 0 && b.data[b.len - 1] != '\n') {
        sb_append(&b, "\n");
    }
    return b.data;
}

static int write_atomic(const char *name, const char *text, struct sbuf *msg) {
    char path[512];
    char tmp[512];
    snprintf(path, sizeof(path), RULES_DIR "/%s", name);
    snprintf(tmp, sizeof(tmp), RULES_DIR "/.%s.tmp.%ld", name, (long)getpid());

    char *normalized = normalize_textarea(text);
    if (!normalized) {
        sb_appendf(msg, "%s: normalize failed\n", name);
        return -1;
    }

    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) {
        sb_appendf(msg, "%s: open failed: %s\n", name, strerror(errno));
        free(normalized);
        return -1;
    }
    write_all(fd, normalized, strlen(normalized));
    if (fsync(fd) < 0) {
        sb_appendf(msg, "%s: fsync failed: %s\n", name, strerror(errno));
    }
    close(fd);
    free(normalized);

    if (rename(tmp, path) < 0) {
        sb_appendf(msg, "%s: rename failed: %s\n", name, strerror(errno));
        unlink(tmp);
        return -1;
    }
    return 0;
}

static bool save_rules(const struct form *f, struct sbuf *msg) {
    const char *policy = f->default_policy ? f->default_policy : "vpn";
    if (strcmp(policy, "vpn") != 0 && strcmp(policy, "direct") != 0) {
        sb_append(msg, "default policy must be vpn or direct\n");
        return false;
    }

    make_backup(msg);
    bool ok = true;
    ok = write_atomic("default-policy.txt", policy, msg) == 0 && ok;
    ok = write_atomic("direct-domains.txt", f->direct_domains, msg) == 0 && ok;
    ok = write_atomic("vpn-domains.txt", f->vpn_domains, msg) == 0 && ok;
    ok = write_atomic("direct-ips.txt", f->direct_ips, msg) == 0 && ok;
    ok = write_atomic("vpn-ips.txt", f->vpn_ips, msg) == 0 && ok;

    if (ok) {
        sb_append(msg, "save: ok\n");
    }
    return ok;
}

static char *run_command(const char *cmd) {
    FILE *fp = popen(cmd, "r");
    if (!fp) {
        return strdup("popen failed\n");
    }
    struct sbuf b;
    sb_init(&b);
    char chunk[512];
    while (fgets(chunk, sizeof(chunk), fp)) {
        if (b.len + strlen(chunk) > MAX_COMMAND_BYTES) {
            sb_append(&b, "\n... output truncated ...\n");
            break;
        }
        sb_append(&b, chunk);
    }
    int rc = pclose(fp);
    sb_appendf(&b, "\nexit=%d\n", rc);
    return b.data;
}

static int b64_value(char c) {
    if (c >= 'A' && c <= 'Z') return c - 'A';
    if (c >= 'a' && c <= 'z') return c - 'a' + 26;
    if (c >= '0' && c <= '9') return c - '0' + 52;
    if (c == '+') return 62;
    if (c == '/') return 63;
    return -1;
}

static char *base64_decode(const char *in) {
    struct sbuf out;
    sb_init(&out);
    int val = 0;
    int bits = -8;
    for (const char *p = in; *p; p++) {
        if (*p == '=') {
            break;
        }
        if (isspace((unsigned char)*p)) {
            continue;
        }
        int v = b64_value(*p);
        if (v < 0) {
            sb_free(&out);
            return NULL;
        }
        val = (val << 6) | v;
        bits += 6;
        if (bits >= 0) {
            char c = (char)((val >> bits) & 0xff);
            sb_appendn(&out, &c, 1);
            bits -= 8;
        }
    }
    return out.data;
}

static int ci_starts_with(const char *s, const char *prefix) {
    while (*prefix) {
        if (tolower((unsigned char)*s) != tolower((unsigned char)*prefix)) {
            return 0;
        }
        s++;
        prefix++;
    }
    return 1;
}

static const char *find_header(const char *headers, const char *name) {
    size_t name_len = strlen(name);
    const char *p = headers;
    while (p && *p) {
        const char *line_end = strstr(p, "\r\n");
        if (!line_end) {
            break;
        }
        if ((size_t)(line_end - p) > name_len && strncasecmp(p, name, name_len) == 0 && p[name_len] == ':') {
            const char *v = p + name_len + 1;
            while (*v == ' ' || *v == '\t') {
                v++;
            }
            return v;
        }
        p = line_end + 2;
    }
    return NULL;
}

static bool authorized(const char *headers) {
    const char *h = find_header(headers, "Authorization");
    if (!h || !ci_starts_with(h, "Basic ")) {
        return false;
    }

    char token[512];
    size_t i = 0;
    h += 6;
    while (*h && *h != '\r' && *h != '\n' && !isspace((unsigned char)*h) && i + 1 < sizeof(token)) {
        token[i++] = *h++;
    }
    token[i] = '\0';

    char *decoded = base64_decode(token);
    if (!decoded) {
        return false;
    }

    char expected[256];
    snprintf(expected, sizeof(expected), "%s:%s", BASIC_USER, BASIC_PASS);
    bool ok = strcmp(decoded, expected) == 0;
    free(decoded);
    return ok;
}

static bool cookie_authorized(const char *headers) {
    const char *h = find_header(headers, "Cookie");
    if (!h) {
        return false;
    }

    const char *end = strstr(h, "\r\n");
    if (!end) {
        return false;
    }

    char needle[128];
    snprintf(needle, sizeof(needle), "%s=", SESSION_COOKIE);
    size_t needle_len = strlen(needle);
    size_t token_len = strlen(session_token);

    const char *p = h;
    while (p < end) {
        while (p < end && (*p == ' ' || *p == '\t' || *p == ';')) {
            p++;
        }
        if ((size_t)(end - p) >= needle_len + token_len &&
            strncmp(p, needle, needle_len) == 0 &&
            strncmp(p + needle_len, session_token, token_len) == 0) {
            const char *after = p + needle_len + token_len;
            if (after == end || *after == ';' || *after == ' ' || *after == '\t') {
                return true;
            }
        }
        const char *semi = memchr(p, ';', (size_t)(end - p));
        if (!semi) {
            break;
        }
        p = semi + 1;
    }
    return false;
}

static bool request_authorized(const char *headers) {
    return cookie_authorized(headers) || authorized(headers);
}

static int hexval(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static char *url_decode(const char *s, size_t n) {
    struct sbuf b;
    sb_init(&b);
    for (size_t i = 0; i < n; i++) {
        if (s[i] == '+') {
            sb_append(&b, " ");
        } else if (s[i] == '%' && i + 2 < n) {
            int a = hexval(s[i + 1]);
            int c = hexval(s[i + 2]);
            if (a >= 0 && c >= 0) {
                char ch = (char)((a << 4) | c);
                sb_appendn(&b, &ch, 1);
                i += 2;
            } else {
                sb_appendn(&b, s + i, 1);
            }
        } else {
            sb_appendn(&b, s + i, 1);
        }
        if (b.len > MAX_FIELD_BYTES) {
            break;
        }
    }
    return b.data;
}

static void form_set(struct form *f, const char *key, char *value) {
    char **slot = NULL;
    if (strcmp(key, "default_policy") == 0) slot = &f->default_policy;
    else if (strcmp(key, "direct_domains") == 0) slot = &f->direct_domains;
    else if (strcmp(key, "vpn_domains") == 0) slot = &f->vpn_domains;
    else if (strcmp(key, "direct_ips") == 0) slot = &f->direct_ips;
    else if (strcmp(key, "vpn_ips") == 0) slot = &f->vpn_ips;
    else if (strcmp(key, "action") == 0) slot = &f->action;
    else if (strcmp(key, "username") == 0) slot = &f->username;
    else if (strcmp(key, "password") == 0) slot = &f->password;

    if (slot) {
        free(*slot);
        *slot = value;
    } else {
        free(value);
    }
}

static struct form parse_form(const char *body, size_t len) {
    struct form f;
    memset(&f, 0, sizeof(f));

    size_t pos = 0;
    while (pos <= len) {
        size_t end = pos;
        while (end < len && body[end] != '&') {
            end++;
        }
        size_t eq = pos;
        while (eq < end && body[eq] != '=') {
            eq++;
        }
        char *key = url_decode(body + pos, eq - pos);
        char *value = NULL;
        if (eq < end) {
            value = url_decode(body + eq + 1, end - eq - 1);
        } else {
            value = strdup("");
        }
        if (key && value) {
            form_set(&f, key, value);
        } else {
            free(value);
        }
        free(key);
        if (end >= len) {
            break;
        }
        pos = end + 1;
    }
    return f;
}

static void free_form(struct form *f) {
    free(f->default_policy);
    free(f->direct_domains);
    free(f->vpn_domains);
    free(f->direct_ips);
    free(f->vpn_ips);
    free(f->action);
    free(f->username);
    free(f->password);
}

static void send_response(int fd, int code, const char *status, const char *type, const char *body, const char *extra) {
    char header[1024];
    int n = snprintf(
        header,
        sizeof(header),
        "HTTP/1.1 %d %s\r\n"
        "Content-Type: %s\r\n"
        "Cache-Control: no-store\r\n"
        "%s"
        "Content-Length: %zu\r\n"
        "Connection: close\r\n"
        "\r\n",
        code,
        status,
        type,
        extra ? extra : "",
        strlen(body)
    );
    if (n > 0) {
        write_all(fd, header, (size_t)n);
    }
    write_all(fd, body, strlen(body));
}

static void send_unauthorized(int fd) {
    const char *body =
        "<!doctype html><html><head><meta charset=\"utf-8\">"
        "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
        "<title>POCO X3 Router Login</title>"
        "<style>body{font-family:system-ui,-apple-system,Segoe UI,sans-serif;margin:0;background:#101418;color:#ecf1f4}"
        "main{max-width:360px;margin:0 auto;padding:28px}label{display:block;margin:14px 0 6px}"
        "input{box-sizing:border-box;width:100%;font:inherit;padding:10px;border-radius:6px;border:1px solid #31414d;background:#0b1014;color:#ecf1f4}"
        "button{margin-top:16px;border:0;border-radius:6px;padding:10px 14px;background:#4ca3ff;color:#071018;font-weight:700}"
        ".err{background:#3a1e23;border:1px solid #7a3540;padding:10px;border-radius:6px}</style></head><body><main>"
        "<h1>POCO X3 Router</h1><p class=\"err\">Login required</p>"
        "<form method=\"post\" action=\"/login\">"
        "<label>Username</label><input name=\"username\" autocomplete=\"username\" value=\"admin\">"
        "<label>Password</label><input name=\"password\" type=\"password\" autocomplete=\"current-password\" autofocus>"
        "<button type=\"submit\">Login</button></form></main></body></html>\n";
    send_response(fd, 200, "OK", "text/html; charset=utf-8", body, NULL);
}

static char *render_login(const char *message) {
    struct sbuf h;
    sb_init(&h);
    sb_append(&h, "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>POCO X3 Router Login</title><style>");
    sb_append(&h, "body{font-family:system-ui,-apple-system,Segoe UI,sans-serif;margin:0;background:#101418;color:#ecf1f4}main{max-width:360px;margin:0 auto;padding:28px}h1{font-size:22px}label{display:block;margin:14px 0 6px}input{box-sizing:border-box;width:100%;font:inherit;padding:10px;border-radius:6px;border:1px solid #31414d;background:#0b1014;color:#ecf1f4}button{margin-top:16px;border:0;border-radius:6px;padding:10px 14px;background:#4ca3ff;color:#071018;font-weight:700}.msg{background:#3a1e23;border:1px solid #7a3540;padding:10px;border-radius:6px}</style></head><body><main>");
    sb_append(&h, "<h1>POCO X3 Router</h1>");
    if (message && *message) {
        sb_append(&h, "<p class=\"msg\">");
        html_escape(&h, message);
        sb_append(&h, "</p>");
    }
    sb_append(&h, "<form method=\"post\" action=\"/login\"><label>Username</label><input name=\"username\" autocomplete=\"username\" value=\"admin\"><label>Password</label><input name=\"password\" type=\"password\" autocomplete=\"current-password\" autofocus><button type=\"submit\">Login</button></form></main></body></html>\n");
    return h.data;
}

static void handle_login(int fd, const char *body, size_t body_len) {
    struct form f = parse_form(body, body_len);
    bool ok = f.username && f.password &&
        strcmp(f.username, auth_user()) == 0 &&
        strcmp(f.password, auth_pass()) == 0;

    if (ok) {
        char extra[512];
        snprintf(
            extra,
            sizeof(extra),
            "Set-Cookie: %s=%s; Path=/; HttpOnly; SameSite=Lax\r\n"
            "Location: /\r\n",
            SESSION_COOKIE,
            session_token
        );
        send_response(fd, 303, "See Other", "text/plain; charset=utf-8", "ok\n", extra);
    } else {
        char *page = render_login("Wrong username or password");
        send_response(fd, 200, "OK", "text/html; charset=utf-8", page, NULL);
        free(page);
    }
    free_form(&f);
}

static void handle_logout(int fd) {
    char extra[512];
    snprintf(
        extra,
        sizeof(extra),
        "Set-Cookie: %s=deleted; Path=/; Max-Age=0; HttpOnly; SameSite=Lax\r\n"
        "Location: /login\r\n",
        SESSION_COOKIE
    );
    send_response(fd, 303, "See Other", "text/plain; charset=utf-8", "logout\n", extra);
}

static void append_textarea(struct sbuf *html, const char *id, const char *title, const char *value) {
    sb_appendf(html, "<section><h2>%s</h2><textarea id=\"%s\" name=\"%s\" spellcheck=\"false\">", title, id, id);
    html_escape(html, value);
    sb_append(html, "</textarea></section>\n");
}

static char *render_page(const char *notice) {
    char *policy = read_file_or_empty(RULES_DIR "/default-policy.txt");
    char *direct_domains = read_file_or_empty(RULES_DIR "/direct-domains.txt");
    char *vpn_domains = read_file_or_empty(RULES_DIR "/vpn-domains.txt");
    char *direct_ips = read_file_or_empty(RULES_DIR "/direct-ips.txt");
    char *vpn_ips = read_file_or_empty(RULES_DIR "/vpn-ips.txt");
    char *status = run_command(STATUS_SCRIPT " 2>&1");

    bool direct_selected = strstr(policy, "direct") != NULL;

    struct sbuf h;
    sb_init(&h);
    sb_append(&h, "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\n");
    sb_append(&h, "<title>POCO X3 Router</title><style>\n");
    sb_append(&h, "body{font-family:system-ui,-apple-system,Segoe UI,sans-serif;margin:0;background:#101418;color:#ecf1f4}main{max-width:980px;margin:0 auto;padding:18px}h1{font-size:22px;margin:0 0 12px}h2{font-size:15px;margin:18px 0 8px}.bar{display:flex;gap:10px;flex-wrap:wrap;align-items:center;background:#1a2229;padding:12px;border-radius:8px}select,button{font:inherit}button{border:0;border-radius:6px;padding:10px 14px;background:#4ca3ff;color:#071018;font-weight:700}.secondary{background:#2c3943;color:#ecf1f4}textarea{box-sizing:border-box;width:100%;min-height:150px;border:1px solid #31414d;background:#0b1014;color:#ecf1f4;border-radius:6px;padding:10px;font-family:ui-monospace,SFMono-Regular,Consolas,monospace;font-size:14px;line-height:1.35}.grid{display:grid;grid-template-columns:1fr;gap:12px}@media(min-width:800px){.grid{grid-template-columns:1fr 1fr}}pre{white-space:pre-wrap;word-break:break-word;background:#0b1014;border:1px solid #31414d;border-radius:6px;padding:10px}.notice{background:#172b1f;border:1px solid #2b6844;padding:10px;border-radius:6px;margin:12px 0}.hint{color:#aab7c0;font-size:13px}</style></head><body><main>\n");
    sb_append(&h, "<h1>POCO X3 Router Rules</h1>\n");
    if (notice && *notice) {
        sb_append(&h, "<div class=\"notice\"><pre>");
        html_escape(&h, notice);
        sb_append(&h, "</pre></div>\n");
    }
    sb_append(&h, "<form method=\"post\" action=\"/save\">\n<div class=\"bar\"><label>Default policy <select name=\"default_policy\">");
    sb_appendf(&h, "<option value=\"vpn\"%s>VPN</option>", direct_selected ? "" : " selected");
    sb_appendf(&h, "<option value=\"direct\"%s>Direct</option>", direct_selected ? " selected" : "");
    sb_append(&h, "</select></label><button name=\"action\" value=\"apply\">Save & Apply</button><button class=\"secondary\" name=\"action\" value=\"save\">Save only</button><a class=\"hint\" href=\"/\">reload</a></div>\n");
    sb_append(&h, "<p class=\"hint\">Domain examples: domain:example.com, full:example.com, keyword:google, *.example.org. IP examples: 1.1.1.1, 8.8.8.0/24, geoip:private. <a class=\"hint\" href=\"/logout\">logout</a></p>\n<div class=\"grid\">\n");
    append_textarea(&h, "direct_domains", "Direct domains", direct_domains);
    append_textarea(&h, "vpn_domains", "VPN domains", vpn_domains);
    append_textarea(&h, "direct_ips", "Direct IPs", direct_ips);
    append_textarea(&h, "vpn_ips", "VPN IPs", vpn_ips);
    sb_append(&h, "</div></form>\n<h2>Status</h2><pre>");
    html_escape(&h, status);
    sb_append(&h, "</pre>\n</main></body></html>\n");

    free(policy);
    free(direct_domains);
    free(vpn_domains);
    free(direct_ips);
    free(vpn_ips);
    free(status);
    return h.data;
}

static char *read_request(int fd, size_t *out_len) {
    struct sbuf req;
    sb_init(&req);
    char chunk[4096];
    ssize_t got;
    ssize_t content_length = 0;
    char *header_end = NULL;

    for (;;) {
        got = read(fd, chunk, sizeof(chunk));
        if (got < 0) {
            if (errno == EINTR) {
                continue;
            }
            sb_free(&req);
            return NULL;
        }
        if (got == 0) {
            break;
        }
        if (req.len + (size_t)got > MAX_REQUEST_BYTES) {
            sb_free(&req);
            return NULL;
        }
        sb_appendn(&req, chunk, (size_t)got);
        header_end = strstr(req.data, "\r\n\r\n");
        if (header_end) {
            const char *h = find_header(req.data, "Content-Length");
            if (h) {
                content_length = strtol(h, NULL, 10);
                if (content_length < 0 || content_length > MAX_REQUEST_BYTES) {
                    sb_free(&req);
                    return NULL;
                }
            }
            size_t headers = (size_t)(header_end - req.data) + 4;
            if (req.len >= headers + (size_t)content_length) {
                break;
            }
        }
    }
    *out_len = req.len;
    return req.data;
}

static void handle_save(int fd, const char *body, size_t body_len) {
    struct form f = parse_form(body, body_len);
    struct sbuf msg;
    sb_init(&msg);

    if (save_rules(&f, &msg) && f.action && strcmp(f.action, "apply") == 0) {
        char *out = run_command(APPLY_SCRIPT " 2>&1");
        sb_append(&msg, "\napply output:\n");
        sb_append(&msg, out);
        free(out);
    }

    char *page = render_page(msg.data);
    send_response(fd, 200, "OK", "text/html; charset=utf-8", page, NULL);
    free(page);
    sb_free(&msg);
    free_form(&f);
}

static void serve_client(int fd) {
    size_t req_len = 0;
    char *req = read_request(fd, &req_len);
    if (!req) {
        send_response(fd, 400, "Bad Request", "text/plain; charset=utf-8", "bad request\n", NULL);
        return;
    }

    char method[16] = {0};
    char path[256] = {0};
    if (sscanf(req, "%15s %255s", method, path) != 2) {
        free(req);
        send_response(fd, 400, "Bad Request", "text/plain; charset=utf-8", "bad request\n", NULL);
        return;
    }

    char *header_end = strstr(req, "\r\n\r\n");
    char *body = header_end ? header_end + 4 : req + req_len;
    size_t body_len = req_len - (size_t)(body - req);

    if (strcmp(method, "GET") == 0 && strcmp(path, "/login") == 0) {
        char *page = render_login("");
        send_response(fd, 200, "OK", "text/html; charset=utf-8", page, NULL);
        free(page);
        free(req);
        return;
    }

    if (strcmp(method, "POST") == 0 && strcmp(path, "/login") == 0) {
        handle_login(fd, body, body_len);
        free(req);
        return;
    }

    if (strcmp(method, "GET") == 0 && strcmp(path, "/logout") == 0) {
        handle_logout(fd);
        free(req);
        return;
    }

    if (!request_authorized(req)) {
        free(req);
        send_unauthorized(fd);
        return;
    }

    if (strcmp(method, "GET") == 0 && (strcmp(path, "/") == 0 || strcmp(path, "/index.html") == 0)) {
        char *page = render_page("");
        send_response(fd, 200, "OK", "text/html; charset=utf-8", page, NULL);
        free(page);
    } else if (strcmp(method, "GET") == 0 && strcmp(path, "/status") == 0) {
        char *out = run_command(STATUS_SCRIPT " 2>&1");
        send_response(fd, 200, "OK", "text/plain; charset=utf-8", out, NULL);
        free(out);
    } else if (strcmp(method, "POST") == 0 && strcmp(path, "/save") == 0) {
        handle_save(fd, body, body_len);
    } else {
        send_response(fd, 404, "Not Found", "text/plain; charset=utf-8", "not found\n", NULL);
    }
    free(req);
}

int main(void) {
    signal(SIGPIPE, SIG_IGN);
    init_session_token();

    int server_fd = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (server_fd < 0) {
        die("socket");
    }

    int reuse = 1;
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons(LISTEN_PORT);
    if (inet_pton(AF_INET, LISTEN_ADDR, &addr.sin_addr) != 1) {
        die("inet_pton");
    }

    if (bind(server_fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        die("bind");
    }
    if (listen(server_fd, 16) < 0) {
        die("listen");
    }

    for (;;) {
        int client_fd = accept4(server_fd, NULL, NULL, SOCK_CLOEXEC);
        if (client_fd < 0) {
            if (errno == EINTR) {
                continue;
            }
            perror("accept");
            continue;
        }
        serve_client(client_fd);
        close(client_fd);
    }
}

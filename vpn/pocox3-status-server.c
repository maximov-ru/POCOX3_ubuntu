#define _GNU_SOURCE

#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

#define LISTEN_ADDR "127.0.0.1"
#define LISTEN_PORT 8765
#define MAX_STATUS_BYTES 2048

static const char fallback[] = "POCO X3 server\n";

static void trim_status(char *buf) {
    size_t len = strlen(buf);
    while (len > 0 && (buf[len - 1] == '\n' || buf[len - 1] == '\r' || buf[len - 1] == ' ' || buf[len - 1] == '\t')) {
        buf[--len] = '\0';
    }
    if (len == 0) {
        snprintf(buf, MAX_STATUS_BYTES, "%s", fallback);
    }
}

static void status_path(char *out, size_t out_len) {
    const char *home = getenv("HOME");
    if (!home || home[0] == '\0') {
        home = "/home/phablet";
    }
    snprintf(out, out_len, "%s/status_text", home);
}

static void read_status(char *out, size_t out_len) {
    char path[512];
    status_path(path, sizeof(path));

    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        snprintf(out, out_len, "%s", fallback);
        return;
    }

    ssize_t got = read(fd, out, out_len - 2);
    close(fd);

    if (got <= 0) {
        snprintf(out, out_len, "%s", fallback);
        return;
    }

    out[got] = '\0';
    trim_status(out);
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

static void serve_client(int client_fd) {
    char request[1024];
    ssize_t ignored = read(client_fd, request, sizeof(request));
    (void)ignored;

    char status[MAX_STATUS_BYTES];
    read_status(status, sizeof(status));

    char body[MAX_STATUS_BYTES + 2];
    int body_len = snprintf(body, sizeof(body), "%s\n", status);
    if (body_len < 0) {
        return;
    }

    char header[512];
    int header_len = snprintf(
        header,
        sizeof(header),
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: text/plain; charset=utf-8\r\n"
        "Cache-Control: no-store\r\n"
        "Access-Control-Allow-Origin: *\r\n"
        "Content-Length: %d\r\n"
        "Connection: close\r\n"
        "\r\n",
        body_len
    );
    if (header_len < 0) {
        return;
    }

    write_all(client_fd, header, (size_t)header_len);
    write_all(client_fd, body, (size_t)body_len);
}

int main(void) {
    signal(SIGPIPE, SIG_IGN);

    int server_fd = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (server_fd < 0) {
        perror("socket");
        return 1;
    }

    int reuse = 1;
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons(LISTEN_PORT);
    if (inet_pton(AF_INET, LISTEN_ADDR, &addr.sin_addr) != 1) {
        perror("inet_pton");
        close(server_fd);
        return 1;
    }

    if (bind(server_fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        perror("bind");
        close(server_fd);
        return 1;
    }

    if (listen(server_fd, 16) < 0) {
        perror("listen");
        close(server_fd);
        return 1;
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

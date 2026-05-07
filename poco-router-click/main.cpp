#include <QDir>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQuickView>
#include <QString>
#include <QUrl>

static QString envValue(const char *name, const QString &fallback)
{
    const QByteArray value = qgetenv(name);
    return value.isEmpty() ? fallback : QString::fromLocal8Bit(value);
}

int main(int argc, char *argv[])
{
    const QString appId = envValue("APP_ID", QStringLiteral("pocorouter.pocox3_app"));
    const QString desktopHint = envValue("DESKTOP_FILE_HINT", appId);

    QCoreApplication::setApplicationName(appId);
    QCoreApplication::setOrganizationName(QStringLiteral("pocox3"));
    QGuiApplication::setDesktopFileName(desktopHint);

    QGuiApplication app(argc, argv);

    const QString qmlPath = QDir(QCoreApplication::applicationDirPath()).filePath(QStringLiteral("Main.qml"));

    QQuickView view;
    view.rootContext()->setContextProperty(QStringLiteral("pocoAppId"), appId);
    view.rootContext()->setContextProperty(QStringLiteral("pocoPackageName"),
                                           QStringLiteral("pocorouter.pocox3"));
    view.setResizeMode(QQuickView::SizeViewToRootObject);
    view.setSource(QUrl::fromLocalFile(qmlPath));
    if (view.status() == QQuickView::Error) {
        return 1;
    }
    view.show();

    return app.exec();
}

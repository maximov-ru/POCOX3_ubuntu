#include <QApplication>
#include <QLabel>
#include <QVBoxLayout>
#include <QWidget>

int main(int argc, char *argv[])
{
    QApplication::setApplicationName(QStringLiteral("poco-router"));
    QApplication::setDesktopFileName(QStringLiteral("poco-router"));
    QApplication::setOrganizationName(QStringLiteral("pocox3"));
    QApplication app(argc, argv);

    QWidget window;
    window.setWindowTitle(QStringLiteral("POCO Router"));
    window.setStyleSheet(QStringLiteral(
        "QWidget { background: #ffd600; color: #111111; }"
        "QLabel { font-size: 54px; font-weight: 600; }"));

    auto *layout = new QVBoxLayout(&window);
    auto *label = new QLabel(QStringLiteral("POCO Router"), &window);
    label->setAlignment(Qt::AlignCenter);
    layout->addWidget(label);

    window.showFullScreen();
    window.raise();
    window.activateWindow();

    return app.exec();
}

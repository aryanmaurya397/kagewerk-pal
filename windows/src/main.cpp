#include "Overlay.h"
#include "Senses.h"
#include <QAction>
#include <QApplication>
#include <QDir>
#include <QFontDatabase>
#include <QIcon>
#include <QLocalServer>
#include <QLocalSocket>
#include <QMenu>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStandardPaths>
#include <QSystemTrayIcon>
#include <QTextStream>

// KagewerkPal.exe            start her, or call her back if she is already running
// KagewerkPal.exe --test DIR  test mode: own settings folder, and she takes commands over a local pipe
int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    app.setApplicationName("KagewerkPal");
    app.setApplicationVersion(PAL_VERSION);
    app.setQuitOnLastWindowClosed(false);
    app.setWindowIcon(QIcon(":/pal/icon.png"));
    const QStringList args = app.arguments();
    const int t = args.indexOf("--test");
    const bool test = t > 0;
    const QString dir = test && t + 1 < args.size() ? args[t + 1] : QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/KagewerkPal";
    const QString pipe = test ? "KagewerkPal-test" : "KagewerkPal-" + qEnvironmentVariable("USERNAME", "me");

    {   // only one of her
        QLocalSocket s;
        s.connectToServer(pipe);
        if (s.waitForConnected(300)) { s.write("hello\n"); s.waitForBytesWritten(500); s.waitForReadyRead(500); return 0; }
    }

    QFontDatabase::addApplicationFont(":/pal/SpaceGrotesk.ttf");
#ifdef Q_OS_WIN
    QFont::insertSubstitution("Noto Color Emoji", "Segoe UI Emoji");
#endif
    QQuickWindow::setDefaultAlphaBuffer(true);

    Senses senses(dir + "/pal.json");
    Overlay view(&senses);
    view.open();
    QQuickItem *root = view.rootObject();
    if (!root) return 2;

    QMenu menu;
    menu.addAction("Show / hide", root, [root] { QMetaObject::invokeMethod(root, "trayToggle"); });
    menu.addAction("Focus timer on / off", root, [root] { QMetaObject::invokeMethod(root, "trayFocus"); });
    menu.addSeparator();
    menu.addAction("Quit", &app, &QCoreApplication::quit);
    QSystemTrayIcon tray(app.windowIcon());
    tray.setToolTip("Kagewerk Pal");
    tray.setContextMenu(&menu);
    QObject::connect(&tray, &QSystemTrayIcon::activated, root, [root](QSystemTrayIcon::ActivationReason r) { if (r == QSystemTrayIcon::Trigger) QMetaObject::invokeMethod(root, "trayToggle"); });
    tray.show();
    QObject::connect(&senses, &Senses::notifyAsked, &tray, [&](const QString &a, const QString &b) { tray.showMessage(a, b, app.windowIcon(), 6000); });
    QObject::connect(&senses, &Senses::quitAsked, &app, &QCoreApplication::quit, Qt::QueuedConnection);
    QObject::connect(&app, &QCoreApplication::aboutToQuit, root, [root] { QMetaObject::invokeMethod(root, "goodbye"); });

    QLocalServer server;
    server.setSocketOptions(QLocalServer::UserAccessOption);
    QLocalServer::removeServer(pipe);
    server.listen(pipe);
    QObject::connect(&server, &QLocalServer::newConnection, root, [&] {
        while (QLocalSocket *s = server.nextPendingConnection()) {
            QObject::connect(s, &QLocalSocket::disconnected, s, &QObject::deleteLater);
            QObject::connect(s, &QLocalSocket::readyRead, root, [&, s] {
                while (s->canReadLine()) {
                    const QString line = QString::fromUtf8(s->readLine()).trimmed();
                    QString reply = "ok";
                    if (line == "hello") QMetaObject::invokeMethod(root, "trayShow");
                    else if (!test) reply = "no";
                    else if (line == "quit") QTimer::singleShot(100, &app, &QCoreApplication::quit);
                    else if (line.startsWith("shot ")) reply = view.grabWindow().save(line.mid(5)) ? "ok" : "failed";
                    else QMetaObject::invokeMethod(root, "command", Q_RETURN_ARG(QString, reply), Q_ARG(QString, line));
                    s->write(reply.toUtf8() + '\n');
                    s->flush();
                }
            });
        }
    });
    return app.exec();
}

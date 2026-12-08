// lunaria-app <name>: runs apps/<name>/Main.qml with the Lunaria.Ui module available.
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QUrl>

#include <cstdio>

static QString envOr(const char *name, const QString &fallback)
{
    const QString v = qEnvironmentVariable(name);
    return v.isEmpty() ? fallback : v;
}

int main(int argc, char *argv[])
{
    if (argc < 2 || argv[1][0] == '\0' || argv[1][0] == '-') {
        std::fprintf(stderr, "usage: lunaria-app <name>\n");
        return 2;
    }
    const QString name = QString::fromLocal8Bit(argv[1]);
    if (name.contains(QLatin1Char('/'))) {
        std::fprintf(stderr, "lunaria-app: invalid app name '%s'\n", argv[1]);
        return 2;
    }

    // Style must be chosen before the application object exists; the apps draw their own chrome.
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QGuiApplication app(argc, argv);
    QGuiApplication::setDesktopFileName(QStringLiteral("lunaria-") + name);
    QGuiApplication::setApplicationName(QStringLiteral("lunaria-") + name);

    const QString share = QDir::homePath() + QStringLiteral("/.local/share/lunaria");
    const QString uiDir = envOr("LUNARIA_UI_DIR", share + QStringLiteral("/ui"));
    const QString appsDir = envOr("LUNARIA_APPS_DIR", share + QStringLiteral("/apps"));
    const QString mainQml = QDir(appsDir).filePath(name + QStringLiteral("/Main.qml"));

    if (!QFile::exists(mainQml)) {
        std::fprintf(stderr, "lunaria-app: %s not found\n", qPrintable(mainQml));
        return 1;
    }

    QQmlApplicationEngine engine;
    engine.addImportPath(uiDir);

    bool failed = false;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [&failed]() { failed = true; QCoreApplication::exit(1); },
                     Qt::QueuedConnection);
    engine.load(QUrl::fromLocalFile(mainQml));
    if (failed || engine.rootObjects().isEmpty())
        return 1;
    return app.exec();
}

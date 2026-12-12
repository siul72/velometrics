#include <QApplication>
#include <QIcon>
#include "MainWindow.h"
#include "../velometrics-core/Metrics/Telemetry.h"

int main(int argc,char** argv){
    qRegisterMetaType<GeoPoint>();

    QApplication app(argc,argv);

    QApplication::setApplicationName("Velometrics");
    QApplication::setOrganizationName("Velometrics");
    QApplication::setApplicationVersion(VELOMETRICS_VERSION);
    QApplication::setWindowIcon(QIcon(":/icons/velometrics.svg"));

    MainWindow mainWindow;
    mainWindow.show();

    return QApplication::exec();
}

#include "VelometricsMenuBar.h"

#include <QAction>
#include <QKeySequence>

#include "../ActionManager/ActionManager.h"

VelometricsMenuBar::VelometricsMenuBar(ActionManager* actions, QWidget* parent):QMenuBar(parent)
                                                                                , m_actions(actions) {


    auto* fileMenu =  addMenu("&File");
    fileMenu->addAction(m_actions->loadTemplate());
    fileMenu->addAction(m_actions->saveTemplate());

    //
    // Activities
    //
    auto* activitiesMenu = addMenu("&Activities");
    activitiesMenu->addAction(m_actions->loadGpx());
    activitiesMenu->addAction(m_actions->loadTcx());

    auto* elementMenu =  addMenu("&Elements");
    elementMenu->addAction(m_actions->removeAction());
    elementMenu->addAction(m_actions->alignTopAction());
    elementMenu->addAction(m_actions->matchSizeAction());
    elementMenu->addAction(m_actions->horizontalDistributionAction());
    //
    // Help
    //

    auto* helpMenu = addMenu("&Help");
    helpMenu->addAction(m_actions->about());
}

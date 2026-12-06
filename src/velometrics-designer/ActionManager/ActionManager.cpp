#include "ActionManager.h"
#include <QAction>
#include <QFileDialog>

#include <QApplication>
#include <QStyle>

static QIcon themedIcon(const QString& themeName,
                        QStyle::StandardPixmap fallback)
{
    QIcon result = QIcon::fromTheme(themeName);

    if (result.isNull())
        result = QApplication::style()->standardIcon(fallback);

    return result;
}


ActionManager::ActionManager(QObject* parent) : QObject(parent){
    m_saveTemplate = new QAction(
    themedIcon("document-save", QStyle::SP_DialogSaveButton),
    tr("Save Template"),
    this);

    m_loadTemplate = new QAction(
        themedIcon("document-open", QStyle::SP_DialogOpenButton),
        tr("Load Template"),
        this);

    m_render = new QAction(
        themedIcon("media-playback-start", QStyle::SP_MediaPlay),
        tr("Render"),
        this);



    m_loadGpx = new QAction(
        themedIcon("document-import", QStyle::SP_DriveHDIcon),
        tr("Load GPX..."),
        this);

    m_loadTcx = new QAction(
        themedIcon("document-import", QStyle::SP_DriveCDIcon),
        tr("Load TCX..."),
        this);

    m_removeAction = new QAction(
    themedIcon("edit-delete", QStyle::SP_TrashIcon),
    tr("Remove Selected"),
    this);

    m_alignTop = new QAction(
        themedIcon("align-horizontal-top", QStyle::SP_ArrowUp),
        tr("Align Top"),
        this);

    m_matchSizeAction = new QAction(
        themedIcon("transform-scale", QStyle::SP_TitleBarMaxButton),
        tr("Match Size"),
        this);

    m_distributeHorizontal = new QAction(
    themedIcon("distribute-horizontal",
               QStyle::SP_ArrowRight),
    tr("Distribute Horizontally"),
    this);

    m_about = new QAction(
        themedIcon("help-about", QStyle::SP_MessageBoxInformation),
        tr("About Velometrics"),
        this);

}


QAction* ActionManager::render() const
{
    return m_render;
}

QAction* ActionManager::loadTemplate() const {
    return m_loadTemplate;
}

QAction* ActionManager::saveTemplate() const {
    return m_saveTemplate;
}

QAction* ActionManager::loadGpx() const {
    return m_loadGpx;
}

QAction* ActionManager::loadTcx() const {
    return m_loadTcx;
}

QAction* ActionManager::removeAction() const {
    return m_removeAction;
}

QAction* ActionManager::alignTopAction() const {
    return m_alignTop;
}

QAction* ActionManager::matchSizeAction() const {

    return m_matchSizeAction;
}

QAction* ActionManager::horizontalDistributionAction() const{
    return m_distributeHorizontal;
}

QAction* ActionManager::about() const
{
    return m_about;
}

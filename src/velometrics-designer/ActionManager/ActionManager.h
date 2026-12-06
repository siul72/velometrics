#pragma once

#include <QObject>
class QAction;
class ActionManager : public QObject {
    Q_OBJECT

public:
    explicit ActionManager(QObject* parent = nullptr);

    [[nodiscard]] QAction* render() const;

    [[nodiscard]] QAction* loadTemplate() const;
    [[nodiscard]] QAction* saveTemplate() const;


    [[nodiscard]] QAction* loadGpx() const;
    [[nodiscard]] QAction* loadTcx() const;


    [[nodiscard]] QAction* removeAction() const;
    [[nodiscard]] QAction* alignTopAction() const;
    [[nodiscard]] QAction* matchSizeAction() const;
    [[nodiscard]] QAction* horizontalDistributionAction() const;

    [[nodiscard]] QAction* about() const;


private:

    QAction* m_saveTemplate;
    QAction* m_loadTemplate;

    QAction* m_loadGpx;
    QAction* m_loadTcx;

    QAction* m_about;
    QAction* m_render;
    QAction* m_removeAction;
    QAction* m_alignTop;
    QAction* m_matchSizeAction;
    QAction* m_distributeHorizontal;
};

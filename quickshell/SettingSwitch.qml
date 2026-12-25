import QtQuick

Setting {
    id: root
    property string key
    signal applied()
    themed: Theme.sets(key)
    Switch { checked: Theme.value(root.key); onToggled: on => { Config.set(root.key, on); root.applied(); } }
}

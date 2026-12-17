






import Foundation

func islcinstalled() -> Bool {
    if Bundle.main.path(forResource: "LCAppInfo", ofType: "plist") != nil {
        globallogger.log(L("\nLiveContainer обнаружен по файлу LCAppInfo.plist."))
        return true
    }

    globallogger.log(L("\nLiveContainer не обнаружен."))
    return false
}

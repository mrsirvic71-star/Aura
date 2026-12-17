import Foundation

extension PosterManager {
    /// Установка .tendies через DarkSword.
    /// Повторяет поведение референсного проекта: после kernel/sandbox escape
    /// файлы PosterBoard пишутся напрямую в контейнеры, найденные по app hash.
    func applyTendiesDarkSword(fileURL: URL, completion: @escaping (Bool, String) -> Void) {
        guard !isInstalling else { return }
        stopContinuousPurgeLoop()
        isInstalling = true
        updateStatus(L("Сброс раздела коллекций..."))

        DispatchQueue.global(qos: .userInteractive).async {
            self.killPosterProcessesSynchronously()
            self.resetCollectionsOnly()
            self.reloadPosterServices()
            usleep(50_000)
            self.updateStatus(L("Установка обоев в коллекции..."))
            self.applyTendies(fileURL: fileURL, isResetOnly: false) { success, msg in
                completion(success, success ? L("Коллекции обновлены! Другие разделы не затронуты.") : msg)
            }
        }
    }

    /// Сброс коллекций через служебный пустой пакет (аналог fixBugWithDummyArchive).
    func fixBugDarkSword(completion: @escaping (Bool, String) -> Void) {
        stopContinuousPurgeLoop()
        isInstalling = true
        updateStatus(L("Подготовка служебного пакета..."))

        DispatchQueue.global(qos: .userInteractive).async {
            var tempFolderToDelete: URL?
            do {
                let dummyZip = try self.createDummyResetTendiesArchive()
                tempFolderToDelete = dummyZip.deletingLastPathComponent()
                self.killPosterProcessesSynchronously()
                self.updateStatus(L("Сброс раздела коллекций..."))
                self.resetCollectionsOnly()
                self.reloadPosterServices()
                usleep(50_000)
                self.updateStatus(L("Применение пакета восстановления..."))
                self.applyTendies(fileURL: dummyZip, isResetOnly: false) { success, msg in
                    if let folder = tempFolderToDelete { try? FileManager.default.removeItem(at: folder) }
                    completion(success, success ? L("Баг коллекций исправлен: коллекции успешно сброшены!") : msg)
                }
            } catch {
                if let folder = tempFolderToDelete { try? FileManager.default.removeItem(at: folder) }
                DispatchQueue.main.async {
                    self.isInstalling = false
                    self.statusMessage = L("Ошибка")
                    completion(false, L("Сбой создания архива: %@", error.localizedDescription))
                }
            }
        }
    }

    /// Полная очистка всех обоев, постеров и кэшей через DarkSword.
    func purgeAllSectionsDarkSword(completion: @escaping (Bool, String) -> Void) {
        guard !isInstalling else { return }
        isInstalling = true
        updateStatus(L("Остановка системных служб обоев..."))
        DispatchQueue.global(qos: .userInteractive).async {
            self.killPosterProcessesSynchronously()
            self.updateStatus(L("Тотальное удаление постеров и кэшей..."))
            self.executeTotalWallpaperPurge()
            self.reloadPosterServices()
            self.startContinuousPurgeLoop()

            DispatchQueue.main.async {
                self.isInstalling = false
                self.statusMessage = L("Все обои полностью удалены")
                completion(true, L("Все системные обои, постеры и кэши полностью очищены!"))
            }
        }
    }
}

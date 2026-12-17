






/*
     pathleak - The dumbest arbitrary path enumeration.
     Copyright (C) 2026 Taj C (forcequit)

     This program is free software: you can redistribute it and/or modify
     it under the terms of the GNU General Public License as published by
     the Free Software Foundation, either version 3 of the License, or
     (at your option) any later version.

     This program is distributed in the hope that it will be useful,
     but WITHOUT ANY WARRANTY; without even the implied warranty of
     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
     GNU General Public License for more details.

     You should have received a copy of the GNU General Public License
     along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

#import "pathleak.h"
#include <sys/fsgetpath.h>
#include <sys/mount.h>
#include <errno.h>
#include <stdlib.h>




NSArray<NSString *> *pathleak(
    NSString *path,
    NSString *baselinePath,
    uint64_t max_inode,
    PathleakProgressHandler progress,
    PathleakDiagnosticHandler diagnostic
) {
    if (path.length == 0 || max_inode < 1) return nil;
    NSString *dir = path;
    while (dir.length > 1 && [dir hasSuffix:@"/"]) {
        dir = [dir substringToIndex:dir.length - 1];
    }

    struct statfs sfs;
    if (statfs(dir.fileSystemRepresentation, &sfs) != 0) {
        if (diagnostic) diagnostic([NSString stringWithFormat:NSLocalizedString(@"Не удалось определить файловую систему каталога %@ (errno %d).", nil), dir, errno]);
        return nil;
    }
    struct statfs baselineFS;
    if (baselinePath.length == 0 || statfs(baselinePath.fileSystemRepresentation, &baselineFS) != 0) {
        if (diagnostic) diagnostic([NSString stringWithFormat:NSLocalizedString(@"Не удалось проверить baseline-файл (errno %d).", nil), errno]);
        return nil;
    }

    fsid_t fsid = sfs.f_fsid;
    BOOL sameFilesystem = sfs.f_fsid.val[0] == baselineFS.f_fsid.val[0]
        && sfs.f_fsid.val[1] == baselineFS.f_fsid.val[1];
    if (!sameFilesystem) {
        if (diagnostic) diagnostic(NSLocalizedString(@"Baseline и целевой каталог находятся в разных файловых системах; сканирование inode отменено.", nil));
        return [NSArray array];
    }

    char prefix[PATH_MAX];
    if (realpath(dir.fileSystemRepresentation, prefix) == NULL) {
        if (diagnostic) diagnostic([NSString stringWithFormat:NSLocalizedString(@"Не удалось канонизировать каталог %@ (errno %d).", nil), dir, errno]);
        return nil;
    }
    size_t prefix_length = strlen(prefix);
    if (prefix_length == 1 && prefix[0] == '/') prefix_length = 0;

    NSFileManager *files = [NSFileManager defaultManager];
    NSMutableArray<NSString *> *result = [NSMutableArray array];
    char buffer[PATH_MAX];
    const uint64_t progressInterval = 5000000;

    for (uint64_t inode = 1; inode <= max_inode; inode++) {
        if (progress && (inode == 1 || inode % progressInterval == 0 || inode == max_inode)) {
            progress(inode, max_inode);
        }
        ssize_t n = fsgetpath(buffer, sizeof(buffer), &fsid, inode);
        if (n <= 0) continue;
        buffer[(n < (ssize_t)sizeof(buffer)) ? n : (ssize_t)sizeof(buffer) - 1] = '\0';

        if ((size_t)n <= prefix_length) continue;
        if (strncmp(buffer, prefix, prefix_length) != 0) continue;
        if (buffer[prefix_length] != '/') continue;
        if (strchr(buffer + prefix_length + 1, '/')) continue;

        NSString *string = [files stringWithFileSystemRepresentation:buffer length:strlen(buffer)];
        if (string) [result addObject:string];
    }
    if (diagnostic) {
        diagnostic([NSString stringWithFormat:NSLocalizedString(@"Сканирование inode завершено: найдено контейнеров-кандидатов — %lu.", nil), (unsigned long)result.count]);
    }
    return result;
}

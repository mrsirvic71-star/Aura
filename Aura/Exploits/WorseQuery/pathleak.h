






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

#ifndef pathleak_h
#define pathleak_h

#import <Foundation/Foundation.h>

typedef void (^PathleakProgressHandler)(uint64_t scanned, uint64_t total);
typedef void (^PathleakDiagnosticHandler)(NSString *message);

NSArray<NSString *> *pathleak(
    NSString *filter,
    NSString *baselinePath,
    uint64_t max_inode,
    PathleakProgressHandler progress,
    PathleakDiagnosticHandler diagnostic
);

#endif

#!/bin/env python3
#
# Copyright (C) 2023 The LineageOS Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

import common
import re

def FullOTA_Assertions(info):
  # backuptool.sh mounts system and product read-write after they are flashed and can copy
  # addon.d files into them. Incremental OTAs only install on unmodified partitions. The build
  # passes --backup=false for user builds, but ota_from_target_files ignores the value.
  common.OPTIONS.backuptool = False
  OTA_Assertions(info, info.input_zip)
  return

def FullOTA_InstallEnd(info):
  OTA_InstallEnd(info)
  return

def IncrementalOTA_Assertions(info):
  OTA_Assertions(info, info.target_zip)
  return

def IncrementalOTA_VerifyBegin(info):
  # Every build has the same (stock) fingerprint, and custom recoveries report their own, so
  # checking it can only reject valid installs. The partitions are verified block by block.
  info.script.AssertSomeFingerprint = lambda *fp: None

  # Always ship the whole boot image instead of a patch, so that a modified one (custom
  # kernel or root) doesn't prevent the update.
  common.Difference.ComputePatch = lambda self: (None, None, None)
  return

def IncrementalOTA_InstallEnd(info):
  info.input_zip = info.target_zip
  # vendor_boot and dtbo are always written, but the boot image only if it changed. Always write
  # it too, as a custom kernel may not boot with the ROM's vendor_boot and dtbo.
  if "boot.img" not in info.output_zip.namelist():
    AddImage(info, "boot.img", "/dev/block/bootdevice/by-name/boot")
  OTA_InstallEnd(info)
  return

def OTA_Assertions(info, input_zip):
  android_info = input_zip.read("OTA/android-info-extra.txt")
  m = re.search(r'require\s+version-bootloader-min\s*=\s*(\S+)', android_info.decode('utf-8'))
  if m:
    bootloader_version = m.group(1)
    cmd = ('assert(samsung_sm7325.verify_bootloader_min("{}") == "1" || abort("ERROR: This package requires Android 13 based firmware. Please upgrade firmware and retry!"););').format(bootloader_version)
    info.script.AppendExtra(cmd)
  return

def AddImage(info, basename, dest):
  data = info.input_zip.read("IMAGES/" + basename)
  common.ZipWriteStr(info.output_zip, basename, data)
  info.script.Print("Patching {} image unconditionally...".format(dest.split('/')[-1]))
  info.script.AppendExtra('package_extract_file("%s", "%s");' % (basename, dest))

def OTA_InstallEnd(info):
  AddImage(info, "dtbo.img", "/dev/block/by-name/dtbo")
  AddImage(info, "vendor_boot.img", "/dev/block/by-name/vendor_boot")
  return

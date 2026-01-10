from argparse import Namespace
from enum import Enum
from winreg import HKEYType


class Message(Enum):
    OK: str = "[  OK  ]"
    WARN: str = "[ WARN ]"
    FAILED: str = "[FAILED]"


def main() -> None:
    arguments: Namespace = parse_arguments()

    if arguments.list:
        get_drives()

    if arguments.set_read_only:
        set_attributes(arguments.set_read_only, True)

    if arguments.set_writable:
        set_attributes(arguments.set_writable, False)

    if arguments.set_global_read_only:
        set_global_attributes(True)

    if arguments.set_global_writable:
        set_global_attributes(False)


def parse_arguments() -> Namespace:
    from argparse import _MutuallyExclusiveGroup, ArgumentParser, Namespace
    from sys import argv

    argument_parser: ArgumentParser = ArgumentParser(description="USB drive inspection and read-only control")
    mutually_exclusive_group: _MutuallyExclusiveGroup = argument_parser.add_mutually_exclusive_group()
    mutually_exclusive_group.add_argument("-l", "--list", action="store_true", help="List removable USB drives")
    mutually_exclusive_group.add_argument("-r", "--set_read_only", type=int,  help="Set removable USB drive to read-only")
    mutually_exclusive_group.add_argument("-w", "--set_writable", type=int, help="Set removable USB drive to writable")
    mutually_exclusive_group.add_argument("-R", "--set_global_read_only", action="store_true", help="Set all removable USB drives to read-only")
    mutually_exclusive_group.add_argument("-W", "--set_global_writable", action="store_true", help="Set all removable USB drives to writable")
    arguments: Namespace = argument_parser.parse_args()

    if len(argv) == 1:
        arguments.list = True

    return arguments


def get_drives() -> None:
    from typing import Any
    from wmi import WMI

    wmi_constructor: Any = WMI()

    # Sort disks by numeric DeviceID (PHYSICALDRIVE#)
    disks: list[Any] = sorted(wmi_constructor.Win32_DiskDrive(), key = lambda d: int(d.DeviceID.upper().replace("\\\\.\\PHYSICALDRIVE", "")))
    disk: Any

    for disk in disks:
        if disk.InterfaceType not in ("IDE", "NVMe", "SATA", "SCSI", "USB"):
            continue

        partition: Any
        logical_disk: Any = None
        has_logical_disks: bool = False        
        total_size: int = 0
        total_used: int = 0

        for partition in disk.associators("Win32_DiskDriveToDiskPartition"):
            for logical_disk in partition.associators("Win32_LogicalDiskToPartition"):
                has_logical_disks: bool = True
                size: int = int(logical_disk.Size or 0)
                free: int = int(logical_disk.FreeSpace or 0)
                total_size += size
                total_used += (size - free)

        # Fallback for partitionless / unformatted disks
        if not has_logical_disks:
            total_size = int(disk.Size or 0)
            total_used = 0

        if total_size == 0:
            continue

        used_percentage: float = (total_used / total_size * 100) if total_size else 0
        device_id: int = int(disk.DeviceID.upper().replace("\\\\.\\PHYSICALDRIVE", ""))
        is_read_only: bool = is_volume_read_only(logical_disk.DeviceID) if logical_disk is not None else False

        # Display
        print(f"DeviceID: {device_id}")
        print(f"Model: {disk.Model}")
        print(f"InterfaceType: {disk.InterfaceType}")
        print(
            f"Size (Used / Total): "
            f"{round(total_used / (1024**3), 2)} / "
            f"{round(total_size / (1024**3), 2)} GB "
            f"({round(used_percentage, 2)}%)"
        )

        if not has_logical_disks:
            print("- Partitions: None (Unformatted / Offline)")

        else:
            for partition in disk.associators("Win32_DiskDriveToDiskPartition"):
                for logical_disk in partition.associators("Win32_LogicalDiskToPartition"):
                    print(f"- Drive Letter: {logical_disk.DeviceID}")
                    print(f"- File System: {logical_disk.FileSystem}")
                    print(f"- Volume Name: {logical_disk.VolumeName}")
                    print(
                        f"- Read-only: "
                        f"{"Yes" if is_read_only else "No"}"
                    )

        print("-" * 5)


def is_volume_read_only(drive_letter: str) -> bool:
    from os import close, makedirs, path, remove, rmdir
    from tempfile import mkstemp

    directory: str = path.join(drive_letter + "\\", ".__writetest__")

    try:
        makedirs(directory, exist_ok=True)
        file_descriptor: int
        filename: str
        file_descriptor, filename = mkstemp(dir=directory)
        close(file_descriptor)
        remove(filename)
        rmdir(directory)

        return False

    except (PermissionError, OSError):
        # Any filesystem-level failure = treat as read-only
        return True


def set_attributes(device_id: int, is_read_only: bool = False) -> None:
    # Prerequisite: Run as Administrator
    ensure_admin()

    from os import remove
    from subprocess import run
    from tempfile import _TemporaryFileWrapper, NamedTemporaryFile

    if is_read_only:
        command = "set"

    else:
        command: str = "clear"

    script = f"""
select disk {device_id}
attributes disk {command} readonly
"""
    temporary_file_wrapper: _TemporaryFileWrapper = NamedTemporaryFile("w", suffix=".txt", delete=False)
    temporary_file_wrapper.write(script)
    temporary_file_wrapper.close()
    script_path: str = temporary_file_wrapper.name

    try:
        run(
            ["diskpart", "/s", script_path],
            capture_output=True,
            check=True,
            text=True
        )

        if is_read_only:
            print(f"{Message.OK.value} Device {device_id} is now read-only.")

        else:
            print(f"{Message.OK.value} Device {device_id} is now writable.")

    except:
        print(f"{Message.FAILED.value} Device {device_id} is not ready.")

    finally:
        remove(script_path)


def set_global_attributes(is_read_only: bool = False) -> None:
    from winreg import CloseKey, CreateKey, OpenKey, HKEY_LOCAL_MACHINE, KEY_SET_VALUE, REG_DWORD, SetValueEx

    # Prerequisite: Run as Administrator
    ensure_admin()
    
    try:
        # Registry path for StorageDevicePolicies
        key_path: str = r"SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"

        # Open or create the key
        key: HKEYType

        try:
            key = OpenKey(HKEY_LOCAL_MACHINE, key_path, 0, KEY_SET_VALUE)

        except FileNotFoundError:
            key = CreateKey(HKEY_LOCAL_MACHINE, key_path)

        # Set the WriteProtect value: 1 = read-only, 0 = writable
        SetValueEx(key, "WriteProtect", 0, REG_DWORD, 1 if is_read_only else 0)
        CloseKey(key)

        if is_read_only:
            print(f"{Message.OK.value} All devices are now read-only.")
            
        else:
            print(f"{Message.OK.value} All devices are now writable.")

    except PermissionError:
        print("f{Message.FAILED.value} Permission denied. Make sure you are running as Administrator.")

    except Exception as e:
        print(f"{Message.FAILED.value} Failed to set USB write protection: {e}")


def ensure_admin() -> None:
    from ctypes import windll
    from sys import exit

    # Check if the script is running as admin.
    try:
        if not windll.shell32.IsUserAnAdmin():
            exit(f"{Message.FAILED.value} This script must be run as Administrator.")
    
    except Exception:
        exit(f"{Message.FAILED.value} Cannot check admin privileges. Run as Administrator.")


if __name__ == "__main__":
    main()

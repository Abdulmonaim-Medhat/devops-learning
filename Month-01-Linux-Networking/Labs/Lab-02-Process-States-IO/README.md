# Lab 02 — Process States & Storage I/O Troubleshooting

## Objective

Create a controlled storage-latency incident in a disposable Fedora VM, observe a process blocked in uninterruptible sleep (`D` state), and investigate the relationship between application processes and the underlying block device.

## Safety boundaries

- This lab uses a **128 MiB file-backed loop device** and a separate Device Mapper device named `io-delay`.
- It does not delay, format, or write directly to the VM's root disk.
- The delay target applies a 15-second delay to I/O operations on the disposable mapped device.
- Do not use this configuration on production systems.
- Allow the I/O operation to finish before removing the mapped device.

## Requirements

- Vagrant 2.4.x
- VMware Workstation and the `vagrant-vmware-desktop` provider
- Cached box: `defanator/fedora-cloud-43`

## Start the VM

From this directory on the Windows host:

```powershell
vagrant validate
vagrant up --provider=vmware_desktop
vagrant ssh
```

The VM is intentionally lightweight: 1 vCPU and 1536 MiB RAM. No application port forwarding is needed.

## Verify the delayed device

Inside Fedora:

```bash
sudo dmsetup targets | grep delay
ls -l /dev/mapper/io-delay
sudo dmsetup table io-delay
sudo blockdev --getsize64 /dev/mapper/io-delay
```

The mapped device is backed by `/var/lib/io-lab/backing.img`, a 128 MiB file attached through a loop device.

## Trigger one delayed write

Open **two SSH sessions** to the same VM.

**Terminal 1 — start the I/O operation:**

```bash
sudo /usr/local/sbin/start-delayed-write
```

This runs one aligned 4 KiB direct write to `/dev/mapper/io-delay`. The command should pause while the device-mapper target delays the I/O.

**Terminal 2 — inspect process state during the pause:**

```bash
ps -C dd -o pid,ppid,stat,wchan:32,comm
ps -eo pid,ppid,stat,wchan:32,comm | awk 'NR == 1 || $3 ~ /^D/'
```

Also inspect I/O pressure and kernel messages:

```bash
vmstat 1 5
cat /proc/pressure/io
sudo journalctl -k -n 30 --no-pager
```

The `D` state may only be visible while the request is in flight. Repeat the single-write test if you miss the window.

## Optional signal experiment

While the `dd` process is visibly in `D` state, note its PID and send SIGKILL:

```bash
sudo kill -KILL <PID>
ps -p <PID> -o pid,stat,wchan:32,comm
```

A task in uninterruptible sleep cannot act on the pending signal until it leaves that wait. Do not repeatedly send signals; observe the process and let the delayed I/O complete.

## Cleanup the lab device

After the write has completed and no `dd` process is using the mapped device:

```bash
sudo /usr/local/sbin/cleanup-io-delay
```

This removes the Device Mapper mapping, detaches the loop device, and deletes the disposable backing file.

## Destroy the VM

From the Windows host, in this lab directory:

```powershell
vagrant destroy -f
```

## Investigation questions

1. What was the PID and process state while the write was blocked?
2. What did the `wchan` field indicate?
3. Did SIGKILL terminate the process immediately while it was in `D` state?
4. What changed after the delayed I/O completed?
5. Why is investigating the shared storage path more useful than repeatedly restarting the affected application?

## References

- [Linux kernel documentation: Device Mapper delay target](https://docs.kernel.org/admin-guide/device-mapper/delay.html)

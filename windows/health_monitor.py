"""Quiet cross-platform system vitals monitor (CPU, RAM, Temp, Battery) using psutil."""

from __future__ import annotations

import psutil
from PyQt6.QtCore import QObject, QTimer, pyqtSignal


class HealthMonitor(QObject):
    updated = pyqtSignal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self.enabled: bool = True
        self.poll_ms: int = 6000
        self.temp_threshold: int = 78
        self.cpu_threshold: int = 85
        self.ram_threshold: int = 85
        self.battery_threshold: int = 20

        self.cpu_percent: int = -1
        self.ram_percent: int = -1
        self.cpu_temp_c: int = -1
        self.has_battery: bool = False
        self.battery_percent: int = -1
        self.is_charging: bool = False

        # Prime psutil cpu_percent so first real tick isn't 0
        try:
            psutil.cpu_percent(interval=None)
        except Exception:
            pass

        self._timer = QTimer(self)
        self._timer.timeout.connect(self.sample_now)

    def configure(
        self,
        enabled: bool,
        poll_seconds: int,
        temp_threshold: int,
        cpu_threshold: int,
        ram_threshold: int,
        battery_threshold: int,
    ) -> None:
        self.enabled = enabled
        self.poll_ms = max(3, int(poll_seconds)) * 1000
        self.temp_threshold = int(temp_threshold)
        self.cpu_threshold = int(cpu_threshold)
        self.ram_threshold = int(ram_threshold)
        self.battery_threshold = int(battery_threshold)
        self._timer.setInterval(self.poll_ms)
        if self.enabled:
            if not self._timer.isActive():
                self._timer.start()
            self.sample_now()
        else:
            self._timer.stop()
            self.updated.emit()

    def sample_now(self) -> None:
        if not self.enabled:
            return
        try:
            self.cpu_percent = int(round(psutil.cpu_percent(interval=None)))
        except Exception:
            self.cpu_percent = -1

        try:
            self.ram_percent = int(round(psutil.virtual_memory().percent))
        except Exception:
            self.ram_percent = -1

        self.cpu_temp_c = self._read_temperature()

        try:
            batt = psutil.sensors_battery()
            if batt is not None:
                self.has_battery = True
                self.battery_percent = max(0, min(100, int(round(batt.percent))))
                self.is_charging = bool(batt.power_plugged)
            else:
                self.has_battery = False
                self.battery_percent = -1
                self.is_charging = False
        except Exception:
            self.has_battery = False
            self.battery_percent = -1
            self.is_charging = False

        self.updated.emit()

    def _read_temperature(self) -> int:
        # Works natively on Linux and on Windows when psutil/thermal drivers expose it
        if hasattr(psutil, "sensors_temperatures"):
            try:
                temps = psutil.sensors_temperatures()
                if temps:
                    for key in ("k10temp", "coretemp", "zenpower", "cpu_thermal", "acpitz"):
                        if key in temps and temps[key]:
                            vals = [e.current for e in temps[key] if e.current and e.current > 0]
                            if vals:
                                return int(round(sum(vals) / len(vals)))
                    for entries in temps.values():
                        vals = [e.current for e in entries if e.current and e.current > 0]
                        if vals:
                            return int(round(vals[0]))
            except Exception:
                pass
        return -1

    @property
    def is_cpu_high(self) -> bool:
        return self.cpu_percent >= self.cpu_threshold

    @property
    def is_ram_high(self) -> bool:
        return self.ram_percent >= self.ram_threshold

    @property
    def is_temp_high(self) -> bool:
        return self.cpu_temp_c >= 0 and self.cpu_temp_c >= self.temp_threshold

    @property
    def is_battery_low(self) -> bool:
        return self.has_battery and not self.is_charging and 0 <= self.battery_percent <= self.battery_threshold

    @property
    def has_alert(self) -> bool:
        return self.enabled and (self.is_temp_high or self.is_cpu_high or self.is_ram_high or self.is_battery_low)

    @property
    def on_battery(self) -> bool:
        return self.has_battery and not self.is_charging

    @property
    def mood_state(self) -> str:
        if not self.enabled:
            return "calm"
        if self.is_temp_high:
            return "hot"
        if self.is_battery_low:
            return "low_battery"
        if self.is_cpu_high or self.is_ram_high:
            return "heavy"
        if self.has_battery and self.is_charging:
            return "charging"
        return "calm"

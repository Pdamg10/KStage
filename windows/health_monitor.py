"""Quiet cross-platform system vitals monitor (CPU, RAM, Temp, Battery) using psutil.

Samples asynchronously on a lightweight daemon worker thread so Windows ACPI/battery
queries never stall startup or cause UI micro-freezes.
"""

from __future__ import annotations

import threading
from typing import Any

import psutil
from PyQt6.QtCore import QObject, QTimer, pyqtSignal


class HealthMonitor(QObject):
    updated = pyqtSignal()
    _sample_ready = pyqtSignal(dict)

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

        self._primed: bool = False
        self._in_flight: bool = False
        self._flight_lock = threading.Lock()

        self._sample_ready.connect(self._apply_sample)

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
        defer_first_ms: int = 0,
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
            if defer_first_ms > 0:
                QTimer.singleShot(defer_first_ms, self.sample_now)
            else:
                self.sample_now()
        else:
            self._timer.stop()
            self.updated.emit()

    def sample_now(self) -> None:
        if not self.enabled:
            return
        with self._flight_lock:
            if self._in_flight:
                return
            self._in_flight = True

        def worker() -> None:
            try:
                if not self._primed:
                    try:
                        psutil.cpu_percent(interval=None)
                    except Exception:
                        pass
                    self._primed = True
                data = self._collect_sample()
                self._sample_ready.emit(data)
            finally:
                with self._flight_lock:
                    self._in_flight = False

        threading.Thread(target=worker, name="KStage-Health", daemon=True).start()

    def _collect_sample(self) -> dict[str, Any]:
        try:
            cpu_pct = int(round(psutil.cpu_percent(interval=None)))
        except Exception:
            cpu_pct = -1

        try:
            ram_pct = int(round(psutil.virtual_memory().percent))
        except Exception:
            ram_pct = -1

        temp_c = self._read_temperature()

        has_batt = False
        batt_pct = -1
        charging = False
        try:
            batt = psutil.sensors_battery()
            if batt is not None:
                has_batt = True
                batt_pct = max(0, min(100, int(round(batt.percent))))
                charging = bool(batt.power_plugged)
        except Exception:
            pass

        return {
            "cpu_percent": cpu_pct,
            "ram_percent": ram_pct,
            "cpu_temp_c": temp_c,
            "has_battery": has_batt,
            "battery_percent": batt_pct,
            "is_charging": charging,
        }

    def _apply_sample(self, data: dict[str, Any]) -> None:
        if not self.enabled:
            return
        prev = (
            self.cpu_percent, self.ram_percent, self.cpu_temp_c,
            self.has_battery, self.battery_percent, self.is_charging,
        )
        self.cpu_percent = int(data["cpu_percent"])
        self.ram_percent = int(data["ram_percent"])
        self.cpu_temp_c = int(data["cpu_temp_c"])
        self.has_battery = bool(data["has_battery"])
        self.battery_percent = int(data["battery_percent"])
        self.is_charging = bool(data["is_charging"])
        now = (
            self.cpu_percent, self.ram_percent, self.cpu_temp_c,
            self.has_battery, self.battery_percent, self.is_charging,
        )
        if now != prev:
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

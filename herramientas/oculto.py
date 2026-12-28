"""Corre un programa en un escritorio de Windows que no se ve: sus ventanas no aparecen ni le sacan el foco a nadie.

Lo usan las pruebas con imagen: para sacar una foto, Godot necesita una ventana de verdad (con --headless no dibuja).
"""
import ctypes
import msvcrt
import os
import subprocess
import tempfile
from ctypes import wintypes as w
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "G:/Godot/Godot_v4.8-stable_win64_console.exe")

_k32 = ctypes.WinDLL("kernel32", use_last_error=True)
_u32 = ctypes.WinDLL("user32", use_last_error=True)
_u32.CreateDesktopW.restype = w.HANDLE
_u32.CreateDesktopW.argtypes = [w.LPCWSTR, w.LPCWSTR, w.LPVOID, w.DWORD, w.DWORD, w.LPVOID]
_k32.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
_k32.GetExitCodeProcess.argtypes = [w.HANDLE, w.LPDWORD]
_k32.TerminateProcess.argtypes = [w.HANDLE, w.UINT]
_k32.CloseHandle.argtypes = [w.HANDLE]
_TODO = 0x10000000  # GENERIC_ALL
_escritorio = None


class _Inicio(ctypes.Structure):  # STARTUPINFOW: el de subprocess no deja elegir el escritorio
    _fields_ = [("cb", w.DWORD), ("r1", w.LPWSTR), ("escritorio", w.LPWSTR), ("titulo", w.LPWSTR), ("medidas", w.DWORD * 7),
                ("banderas", w.DWORD), ("mostrar", w.WORD), ("r2", w.WORD), ("r3", w.LPVOID), ("entrada", w.HANDLE),
                ("salida", w.HANDLE), ("errores", w.HANDLE)]


class _Proceso(ctypes.Structure):
    _fields_ = [("proceso", w.HANDLE), ("hilo", w.HANDLE), ("pid", w.DWORD), ("tid", w.DWORD)]


def correr(args, timeout=900):
    """Espera a que termine y devuelve su salida (texto y errores juntos)."""
    global _escritorio
    _escritorio = _escritorio or _u32.CreateDesktopW("pruebas_combinada", None, None, 0, _TODO, None)
    if not _escritorio:
        raise ctypes.WinError(ctypes.get_last_error())
    with tempfile.TemporaryFile() as f:
        h = msvcrt.get_osfhandle(f.fileno())
        _k32.SetHandleInformation(w.HANDLE(h), 1, 1)  # que lo herede el programa
        ini = _Inicio(cb=ctypes.sizeof(_Inicio), escritorio="winsta0\\pruebas_combinada", banderas=0x100, salida=h, errores=h)
        p = _Proceso()
        linea = ctypes.create_unicode_buffer(subprocess.list2cmdline(args))
        if not _k32.CreateProcessW(None, linea, None, None, True, 0x08000000, None, None, ctypes.byref(ini), ctypes.byref(p)):
            raise ctypes.WinError(ctypes.get_last_error())
        try:
            if _k32.WaitForSingleObject(p.proceso, int(timeout * 1000)):
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)  # el de consola abre otro
                raise subprocess.TimeoutExpired(args, timeout)
        finally:
            _k32.CloseHandle(p.hilo)
            _k32.CloseHandle(p.proceso)
        f.seek(0)
        return f.read().decode("utf-8", "replace")


def godot(*args, timeout=900):
    """Corre el proyecto en Godot, con dibujo pero sin ventana a la vista."""
    return correr([GODOT, "--path", str(RAIZ), *args], timeout)

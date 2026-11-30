# Protected & Encrypted by PyGuard v1.0 (dev: p0rygon / esrarcash)
def _pyguard_boot(_s85: str, _t: str, _c85: str, _g: dict) -> None:
    import base64 as _b, hashlib as _h, hmac as _hm, lzma as _l, sys as _s
    if _s.gettrace() is not None:
        raise SystemExit('PyGuard: Debugger / Trace tespit edildi!')
    _dk = _h.pbkdf2_hmac('sha256', b'PyGuard_v1.0_p0rygon_esrarcash_256bit_master_secret_2026modules/__init__.py', _b.b85decode(_s85), 10000, dklen=32)
    _ct = _b.b85decode(_c85)
    if not _hm.compare_digest(_hm.new(_dk, _ct, _h.sha256).hexdigest(), _t):
        raise SystemExit('PyGuard: Dosya bütünlüğü doğrulaması başarısız!')
    _ks = b''.join(_h.sha256(_dk + _i.to_bytes(4, 'big')).digest() for _i in range(0, len(_ct), 32))[:len(_ct)]
    _pt = (int.from_bytes(_ct, 'big') ^ int.from_bytes(_ks, 'big')).to_bytes(len(_ct), 'big') if _ct else b''
    _co = compile(_l.decompress(_pt).decode('utf-8'), _g.get('__file__', '<pyguard>'), 'exec', optimize=1)
    _g.pop('_pyguard_boot', None)
    exec(_co, _g)
_pyguard_boot('IRLr|)%+@z|4H-xh<9|h', '0fddbcd1fb0dd1a65936880da6621f4a55120a84d813b52aecec58407560d372', 'z1WZBbHS{0`ue1Keq^%>c`1Kre>QNIKvM1|T%13pMpYOwz3}zht#|G5J0>@XlS?da49%IjZF#%v-y+<zU#v;0$Z>}mM<ui-9eQEzookh%ZbsbA%$BOO', globals())

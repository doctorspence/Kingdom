"""A small reader for Godot .tres text resources (stdlib only).

read_tres(path) -> {"resource": {...}, "ext": {id: path}, "sub": {id: {...}}}
Values become plain Python: numbers, strings, lists, dicts. ExtResource("id") becomes
{"$ext": "res://..."}; SubResource("id") becomes the sub-resource's own dict; Color(...)
becomes "#rrggbb"; Vector2/Vector2i become [x, y].
"""
import re

_HEADER = re.compile(r'^\[(\w+)(.*)\]\s*$')
_ATTR = re.compile(r'(\w+)=("(?:[^"\\]|\\.)*"|\S+)')


class _Parser:
    def __init__(self, text, ext, sub):
        self.s, self.i, self.ext, self.sub = text, 0, ext, sub

    def ws(self):
        while self.i < len(self.s) and self.s[self.i] in " \t\r\n,":
            self.i += 1

    def value(self):
        self.ws()
        s, i = self.s, self.i
        c = s[i]
        if c == '"':
            return self.string()
        if c == '&' and s[i + 1] == '"':
            self.i += 1
            return self.string()
        if c == '[':
            self.i += 1
            out = []
            while True:
                self.ws()
                if self.s[self.i] == ']':
                    self.i += 1
                    return out
                out.append(self.value())
        if c == '{':
            self.i += 1
            out = {}
            while True:
                self.ws()
                if self.s[self.i] == '}':
                    self.i += 1
                    return out
                k = self.value()
                self.ws()
                if self.s[self.i] == ':':
                    self.i += 1
                out[str(k)] = self.value()
        m = re.compile(r'[A-Za-z_][\w]*(\[[^\]]*\])?').match(s, i)
        if m and s[m.end():m.end() + 1] == '(':
            name = m.group(0).split('[')[0]
            self.i = m.end() + 1
            args = []
            while True:
                self.ws()
                if self.s[self.i] == ')':
                    self.i += 1
                    break
                args.append(self.value())
            return self.call(name, args)
        m = re.compile(r'[^\s,\]\})]+').match(s, i)
        self.i = m.end()
        tok = m.group(0)
        if tok == 'true':
            return True
        if tok == 'false':
            return False
        if tok == 'null':
            return None
        try:
            return int(tok)
        except ValueError:
            pass
        try:
            return float(tok)
        except ValueError:
            return tok

    def string(self):
        j = self.i + 1
        out = []
        while self.s[j] != '"':
            if self.s[j] == '\\':
                j += 1
                if self.s[j] == 'u' and re.fullmatch(r'[0-9a-fA-F]{4}', self.s[j + 1:j + 5]):
                    out.append(chr(int(self.s[j + 1:j + 5], 16)))
                    j += 4
                else:
                    out.append({'n': '\n', 't': '\t'}.get(self.s[j], self.s[j]))
            else:
                out.append(self.s[j])
            j += 1
        self.i = j + 1
        return ''.join(out)

    def call(self, name, args):
        if name == 'ExtResource':
            return {'$ext': self.ext.get(args[0], args[0])}
        if name == 'SubResource':
            return self.sub.get(args[0], {})
        if name == 'Color':
            r, g, b = (max(0, min(255, round(float(x) * 255))) for x in args[:3])
            return '#%02x%02x%02x' % (r, g, b)
        if name in ('Array', 'Dictionary') and len(args) == 1:
            return args[0]
        return args


def _parse_block(text, ext, sub):
    p = _Parser(text, ext, sub)
    out = {}
    while True:
        p.ws()
        if p.i >= len(p.s):
            return out
        m = re.compile(r'([\w/]+)\s*=').match(p.s, p.i)
        if not m:
            # skip an unreadable line
            nl = p.s.find('\n', p.i)
            p.i = len(p.s) if nl < 0 else nl + 1
            continue
        p.i = m.end()
        try:
            out[m.group(1)] = p.value()
        except (IndexError, AttributeError):
            return out


def read_tres(path):
    with open(path, encoding='utf-8', errors='replace') as f:
        lines = f.read().splitlines()
    sections, cur = [], None
    for line in lines:
        h = _HEADER.match(line)
        if h and not line.startswith('[ ') and '=' not in line.split(']')[0].split()[0]:
            cur = {'kind': h.group(1), 'attrs': dict((k, v.strip('"')) for k, v in _ATTR.findall(h.group(2))), 'body': []}
            sections.append(cur)
        elif cur is not None:
            cur['body'].append(line)
    ext, sub, res = {}, {}, {}
    for s in sections:
        if s['kind'] == 'ext_resource':
            ext[s['attrs'].get('id')] = s['attrs'].get('path', '')
    for s in sections:
        if s['kind'] == 'sub_resource':
            sub[s['attrs'].get('id')] = _parse_block('\n'.join(s['body']), ext, sub)
        elif s['kind'] == 'resource':
            res = _parse_block('\n'.join(s['body']), ext, sub)
    return {'resource': res, 'ext': ext, 'sub': sub}

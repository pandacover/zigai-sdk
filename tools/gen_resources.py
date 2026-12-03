#!/usr/bin/env python3
"""Generates Zig resource modules from openai-node TypeScript sources.

Usage: gen.py <openai-node/src/resources> <out dir (zigai src/resources)>
"""
import os, re, sys, json

SRC = sys.argv[1]
OUT = sys.argv[2]

ROOTS = ['admin', 'skills', 'safety', 'decisions.ts', 'content-provenance-checks.ts']
EXTRA = ['shared.ts']

# ---------------------------------------------------------------- tokenizer
TOK = re.compile(r"""
 (?P<doc>/\*\*.*?\*/)
|(?P<cmt>/\*.*?\*/|//[^\n]*)
|(?P<ws>\s+)
|(?P<str>'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")
|(?P<tpl>`(?:[^`\\]|\\.)*`)
|(?P<num>-?\d+(?:\.\d+)?)
|(?P<id>[A-Za-z_$][A-Za-z0-9_$]*)
|(?P<arrow>=>)
|(?P<p>[{}()\[\]<>|&;:,?=.!*+\-/%@^~])
""", re.S | re.X)


def tokenize(s):
    out = []
    doc = None
    pos = 0
    while pos < len(s):
        m = TOK.match(s, pos)
        if not m:
            raise Exception('tokenize error at %r' % s[pos:pos + 40])
        pos = m.end()
        k = m.lastgroup
        v = m.group(k)
        if k == 'ws' or k == 'cmt':
            continue
        if k == 'doc':
            doc = v
            continue
        out.append((k, v, doc))
        doc = None
    out.append(('eof', '', None))
    return out


def clean_doc(d):
    if not d:
        return []
    d = d[3:-2]
    lines = []
    for l in d.split('\n'):
        l = l.strip()
        if l.startswith('*'):
            l = l[1:]
            if l.startswith(' '):
                l = l[1:]
        lines.append(l.rstrip())
    while lines and not lines[0]:
        lines.pop(0)
    while lines and not lines[-1]:
        lines.pop()
    # Drop TS code examples, they do not apply to Zig.
    res = []
    skip = False
    for l in lines:
        if l.startswith('@example'):
            break
        if l.startswith('```'):
            skip = not skip
            continue
        if skip:
            continue
        res.append(l.replace('—', '-').replace('–', '-'))
    while res and not res[-1]:
        res.pop()
    return res


class P:
    def __init__(self, toks):
        self.t = toks
        self.i = 0

    def peek(self, o=0):
        return self.t[self.i + o]

    def next(self):
        t = self.t[self.i]
        self.i += 1
        return t

    def at(self, v, o=0):
        return self.t[self.i + o][1] == v and self.t[self.i + o][0] in ('p', 'id', 'arrow')

    def expect(self, v):
        t = self.next()
        if t[1] != v:
            raise Exception('expected %r got %r near %r' % (v, t, [x[1] for x in self.t[self.i - 10:self.i + 10]]))
        return t

    def skip_balanced(self):
        # at an opening bracket
        open_ = self.next()[1]
        close = {'{': '}', '(': ')', '[': ']', '<': '>'}[open_]
        depth = 1
        while depth:
            k, v, _ = self.next()
            if k == 'eof':
                raise Exception('eof')
            if k == 'p' and v == open_:
                depth += 1
            elif k == 'p' and v == close:
                depth -= 1

    def skip_stmt(self):
        depth = 0
        while True:
            k, v, _ = self.peek()
            if k == 'eof':
                return
            if k == 'p' and v in '{([':
                depth += 1
            elif k == 'p' and v in '})]':
                if depth == 0:
                    return
                depth -= 1
                if depth == 0 and v == '}':
                    self.next()
                    # statement ended with a block unless followed by more expr
                    if self.at(';'):
                        self.next()
                    return
            elif k == 'p' and v == ';' and depth == 0:
                self.next()
                return
            self.next()

    # ---- types
    def type_expr(self):
        if self.at('|'):
            self.next()
        members = [self.inter()]
        while self.at('|'):
            self.next()
            members.append(self.inter())
        return members[0] if len(members) == 1 else ('union', members)

    def inter(self):
        parts = [self.postfix()]
        while self.at('&'):
            self.next()
            parts.append(self.postfix())
        return parts[0] if len(parts) == 1 else ('inter', parts)

    def postfix(self):
        t = self.primary()
        while self.at('[') and self.at(']', 1):
            self.next(); self.next()
            t = ('array', t)
        return t

    def primary(self):
        k, v, _ = self.peek()
        if k == 'str':
            self.next()
            return ('lit', json.loads(v) if v[0] == '"' else v[1:-1].replace("\\'", "'"))
        if k == 'num':
            self.next()
            return ('numlit', v)
        if self.at('('):
            self.next()
            t = self.type_expr()
            self.expect(')')
            return t
        if self.at('{'):
            return ('obj', self.members())
        if self.at('['):
            self.next()
            items = []
            while not self.at(']'):
                items.append(self.type_expr())
                if self.at(','):
                    self.next()
            self.next()
            return ('tuple', items)
        if k == 'id':
            name = self.next()[1]
            while self.at('.'):
                self.next()
                name += '.' + self.next()[1]
            args = []
            if self.at('<'):
                self.next()
                while not self.at('>'):
                    args.append(self.type_expr())
                    if self.at(','):
                        self.next()
                self.next()
            if name == 'Array' and len(args) == 1:
                return ('array', args[0])
            return ('ref', name, args)
        raise Exception('bad type token %r near %r' % (self.peek(), [x[1] for x in self.t[self.i - 10:self.i + 10]]))

    def members(self):
        self.expect('{')
        ms = []
        while not self.at('}'):
            doc = self.peek()[2]
            if self.at('['):
                # index signature
                self.next()
                self.next()  # key
                self.expect(':')
                self.type_expr()
                self.expect(']')
                self.expect(':')
                t = self.type_expr()
                ms.append({'index': True, 'type': t})
            else:
                readonly = False
                k, name, _ = self.next()
                if name == 'readonly' and not self.at(':') and not self.at('?'):
                    name = self.next()[1]
                if k == 'str':
                    name = name[1:-1]
                opt = False
                if self.at('?'):
                    self.next()
                    opt = True
                self.expect(':')
                t = self.type_expr()
                ms.append({'name': name, 'opt': opt, 'type': t, 'doc': clean_doc(doc)})
            if self.at(';') or self.at(','):
                self.next()
        self.next()
        return ms

    # ---- declarations
    def decls(self, until_close=False):
        out = []
        while True:
            if until_close and self.at('}'):
                self.next()
                return out
            k, v, doc = self.peek()
            if k == 'eof':
                return out
            if v == 'export' and k == 'id':
                self.next()
                k2, v2, _ = self.peek()
                if v2 == 'interface':
                    self.next()
                    name = self.next()[1]
                    ext = []
                    if self.at('extends'):
                        self.next()
                        while True:
                            ext.append(self.primary())
                            if self.at(','):
                                self.next()
                                continue
                            break
                    ms = self.members()
                    out.append({'kind': 'interface', 'name': name, 'extends': ext, 'members': ms, 'doc': clean_doc(doc)})
                    continue
                if v2 == 'type':
                    self.next()
                    name = self.next()[1]
                    if self.at('<'):
                        self.skip_balanced()
                    self.expect('=')
                    t = self.type_expr()
                    if self.at(';'):
                        self.next()
                    out.append({'kind': 'type', 'name': name, 'type': t, 'doc': clean_doc(doc)})
                    continue
                if v2 == 'namespace':
                    self.next()
                    name = self.next()[1]
                    self.expect('{')
                    ds = self.decls(until_close=True)
                    out.append({'kind': 'ns', 'name': name, 'decls': ds})
                    continue
                if v2 == 'class':
                    start = self.i
                    self.skip_stmt()
                    out.append({'kind': 'class', 'toks': (start, self.i), 'doc': clean_doc(doc)})
                    continue
                self.skip_stmt()
                continue
            self.skip_stmt()


# ---------------------------------------------------------------- files
def ts_files():
    res = []
    for r in ROOTS + EXTRA:
        p = os.path.join(SRC, r)
        if os.path.isdir(p):
            for dp, dn, fn in os.walk(p):
                for f in fn:
                    if f.endswith('.ts'):
                        res.append(os.path.relpath(os.path.join(dp, f), SRC))
        else:
            res.append(r)
    return sorted(res)


def is_barrel(rel):
    base = rel[:-3]
    if rel.endswith('index.ts'):
        return True
    if os.path.isdir(os.path.join(SRC, base)) and os.path.exists(os.path.join(SRC, base, os.path.basename(base) + '.ts')):
        return True
    return False


def resolve_import(rel, spec):
    d = os.path.dirname(rel)
    p = os.path.normpath(os.path.join(d, spec))
    if os.path.exists(os.path.join(SRC, p + '.ts')):
        cand = p + '.ts'
        if is_barrel(cand):
            b = os.path.basename(p)
            return os.path.join(p, b + '.ts')
        return cand
    if os.path.isdir(os.path.join(SRC, p)):
        b = os.path.basename(p)
        if os.path.exists(os.path.join(SRC, p, b + '.ts')):
            return os.path.join(p, b + '.ts')
    return None


class File:
    def __init__(self, rel):
        self.rel = rel
        self.src = open(os.path.join(SRC, rel)).read()
        self.toks = tokenize(self.src)
        self.p = P(self.toks)
        self.decls = self.p.decls()
        self.ns_imports = {}   # alias -> rel
        self.named = {}        # name -> (rel, origname)
        for m in re.finditer(r"import \* as (\w+) from '([^']+)'", self.src):
            r = resolve_import(rel, m.group(2))
            if r:
                self.ns_imports[m.group(1)] = r
        for m in re.finditer(r"import \{([^}]*)\} from '([^']+)'", self.src, re.S):
            r = resolve_import(rel, m.group(2))
            if not r:
                continue
            for item in m.group(1).split(','):
                item = item.strip().replace('type ', '')
                if not item:
                    continue
                if ' as ' in item:
                    a, b = item.split(' as ')
                    self.named[b.strip()] = (r, a.strip())
                else:
                    self.named[item] = (r, item)
        # symbol table: qualified name -> decl; interface+namespace merge
        self.syms = {}
        self._index(self.decls, [])

    def _index(self, decls, path):
        for d in decls:
            if d['kind'] in ('interface', 'type'):
                q = '.'.join(path + [d['name']])
                ex = self.syms.get(q)
                if ex and ex.get('kind') == 'ns':
                    d['children'] = ex['children']
                self.syms[q] = d
                d.setdefault('children', [])
                d['qname'] = q
            elif d['kind'] == 'ns':
                q = '.'.join(path + [d['name']])
                ex = self.syms.get(q)
                if ex:
                    ex.setdefault('children', []).extend(d['decls'])
                else:
                    self.syms[q] = {'kind': 'ns', 'name': d['name'], 'children': d['decls'], 'qname': q}
                self._index(d['decls'], path + [d['name']])


FILES = {}
for rel in ts_files():
    if rel in ('admin.ts', 'skills.ts', 'safety.ts') or is_barrel(rel):
        continue
    FILES[rel] = File(rel)


def zig_path(rel):
    p = rel[:-3].replace('-', '_')
    return p + '.zig'


def rel_import(from_rel, to_rel):
    a = os.path.dirname(zig_path(from_rel))
    b = zig_path(to_rel)
    return os.path.relpath(b, a if a else '.')


# ---------------------------------------------------------------- resolution
ZIG_KW = set('''addrspace align allowzero and anyframe anytype asm break callconv catch comptime const continue
defer else enum errdefer error export extern fn for if inline linksection noalias noinline nosuspend opaque or
orelse packed pub resume return struct suspend switch test threadlocal try union unreachable usingnamespace var
volatile while type bool void anyerror null undefined true false'''.split())


def zid(n):
    if n in ZIG_KW or not re.match(r'^[A-Za-z_][A-Za-z0-9_]*$', n) or n in ('i64', 'f64', 'u8', 'std'):
        return '@"%s"' % n
    return n


def lookup(f, scope, name):
    """Returns (file, decl) for a TS reference `name` seen in scope list."""
    parts = name.split('.')
    # local scopes
    for i in range(len(scope), -1, -1):
        q = '.'.join(scope[:i] + [parts[0]])
        if q in f.syms:
            full = '.'.join(scope[:i] + parts)
            if full in f.syms:
                return f, f.syms[full]
            return None
    if parts[0] in f.ns_imports:
        tf = FILES.get(f.ns_imports[parts[0]])
        if tf is None:
            return None
        return lookup(tf, [], '.'.join(parts[1:]))
    if parts[0] in f.named:
        r, orig = f.named[parts[0]]
        tf = FILES.get(r)
        if tf is None:
            return None
        return lookup(tf, [], '.'.join([orig] + parts[1:]))
    return None


INT_NAME = re.compile(r'(_at$|^created$|^limit$|tokens$|^num_|_count$|^count$|^start_time$|^end_time$|^bucket_width$|^page_size$|requests$|^n_|^expires_in|_in_seconds$|^images$|^characters$|^http_status$|^status_codes$)')


def num_type(field):
    return 'i64' if field and INT_NAME.search(field) else 'f64'


class Gen:
    """Generates Zig for one output file."""

    def __init__(self, f):
        self.f = f
        self.imports = {}  # zig alias -> path
        self.params_ctx = False

    def ref_name(self, tf, decl):
        if tf is self.f:
            return 'Root.' + '.'.join(zid(x) for x in decl['qname'].split('.'))
        alias = 'M_' + re.sub(r'\W', '_', zig_path(tf.rel)[:-4])
        self.imports[alias] = rel_import(self.f.rel, tf.rel)
        return alias + '.' + '.'.join(zid(x) for x in decl['qname'].split('.'))

    def classify(self, t, f, scope, seen=None):
        """Returns one of str num bool obj arr null other, following aliases."""
        seen = seen or set()
        k = t[0]
        if k == 'lit':
            return 'str'
        if k == 'numlit':
            return 'num'
        if k == 'array':
            return 'arr'
        if k == 'obj':
            if any(m.get('index') for m in t[1]):
                return 'map'
            return 'obj'
        if k == 'union':
            cs = set(self.classify(m, f, scope, seen) for m in t[1]) - {'null'}
            if len(cs) == 1:
                return cs.pop()
            return 'other'
        if k == 'ref':
            n = t[1]
            if n in ('string',):
                return 'str'
            if n == 'number':
                return 'num'
            if n == 'boolean' or n in ('true', 'false'):
                return 'bool'
            if n in ('null', 'undefined'):
                return 'null'
            r = lookup(f, scope, n)
            if not r:
                return 'other'
            tf, d = r
            if d['kind'] == 'interface':
                return 'obj'
            if d['kind'] == 'type':
                key = (tf.rel, d['qname'])
                if key in seen:
                    return 'other'
                seen.add(key)
                return self.classify(d['type'], tf, d['qname'].split('.')[:-1], seen)
        return 'other'

    def obj_members(self, t, f, scope, seen=None):
        """Flattened list of (member, file, scope) for an object-ish type."""
        seen = seen or set()
        if t[0] == 'obj':
            return [(m, f, scope) for m in t[1] if not m.get('index')]
        if t[0] == 'union':
            res = []
            for m in t[1]:
                if self.classify(m, f, scope) == 'null':
                    continue
                res += self.obj_members(m, f, scope, seen)
            return res
        if t[0] == 'ref':
            r = lookup(f, scope, t[1])
            if not r:
                return []
            tf, d = r
            key = (tf.rel, d['qname'])
            if key in seen:
                return []
            seen.add(key)
            if d['kind'] == 'interface':
                return self.iface_members(tf, d)
            if d['kind'] == 'type':
                return self.obj_members(d['type'], tf, d['qname'].split('.')[:-1], seen)
        return []

    def iface_members(self, tf, d):
        scope = d['qname'].split('.')[:-1]
        res = []
        for e in d['extends']:
            res += base_members(self, tf, scope, e)
        res += [(m, tf, scope) for m in d['members'] if not m.get('index')]
        # later definitions override earlier ones
        out = {}
        for m in res:
            out[m[0]['name']] = m
        return list(out.values())

    def type_of(self, t, f, scope, field=None, depth=0):
        """Zig type string (without optional) and whether null is allowed."""
        k = t[0]
        if k == 'union':
            mem = [m for m in t[1] if self.classify(m, f, scope) != 'null']
            nullable = len(mem) != len(t[1])
            if len(mem) == 1:
                z, n2 = self.type_of(mem[0], f, scope, field, depth)
                return z, nullable or n2
            cs = set(self.classify(m, f, scope) for m in mem)
            if cs == {'str'}:
                return '[]const u8', nullable
            if cs == {'num'}:
                return num_type(field), nullable
            if cs == {'bool'}:
                return 'bool', nullable
            if cs == {'obj'}:
                if self.params_ctx:
                    u = self.tagged_union(mem, f, scope, depth)
                    if u:
                        return u, nullable
                return self.merged_struct(t, f, scope, depth), nullable
            # Uploadable or Array<Uploadable>
            if all(self.is_upload(m) for m in mem):
                return '[]const common.File', nullable
            return 'std.json.Value', nullable
        if k == 'lit':
            return '[]const u8', False
        if k == 'numlit':
            return num_type(field), False
        if k == 'array':
            z, n = self.type_of(t[1], f, scope, field, depth)
            if n:
                z = '?' + z
            return '[]const ' + z, False
        if k == 'tuple':
            return 'std.json.Value', False
        if k == 'inter':
            return self.merged_struct(('union', t[1]), f, scope, depth, all_optional=False), False
        if k == 'obj':
            idx = [m for m in t[1] if m.get('index')]
            if idx and len(idx) == len(t[1]):
                vt, _ = self.type_of(idx[0]['type'], f, scope, None, depth)
                if vt in ('[]const u8', 'f64', 'i64', 'bool'):
                    return 'std.json.ArrayHashMap(%s)' % vt, False
                return 'std.json.Value', False
            return self.struct_body([(m, f, scope) for m in t[1] if not m.get('index')], depth), False
        if k == 'ref':
            n = t[1]
            if n == 'string':
                return '[]const u8', False
            if n == 'number':
                return num_type(field), False
            if n in ('boolean', 'true', 'false'):
                return 'bool', False
            if n in ('null', 'undefined'):
                return 'void', True
            if n in ('unknown', 'any', 'object'):
                return 'std.json.Value', False
            if n == 'Record':
                vt, _ = self.type_of(t[2][1], f, scope, None, depth)
                if vt in ('[]const u8', 'f64', 'i64', 'bool'):
                    return 'std.json.ArrayHashMap(%s)' % vt, False
                return 'std.json.Value', False
            if n in ('CursorPage', 'ConversationCursorPage', 'NextCursorPage', 'TokenPage', 'Page'):
                z, _ = self.type_of(t[2][0], f, scope, None, depth)
                return 'common.List(%s)' % z, False
            if n == 'Uploadable':
                return 'common.File', False
            r = lookup(f, scope, n)
            if not r:
                print('warn: unresolved %s in %s' % (n, f.rel), file=sys.stderr)
                return 'std.json.Value', False
            tf, d = r
            if d['kind'] == 'ns':
                return 'std.json.Value', False
            REFS.add((tf.rel, d['qname']))
            if d['kind'] == 'type':
                c = self.classify(d['type'], tf, d['qname'].split('.')[:-1])
                if c in ('str', 'num', 'bool'):
                    # Inline scalars so numbers pick the field's int/float type.
                    z, n2 = self.type_of(d['type'], tf, d['qname'].split('.')[:-1], field, depth)
                    return z if tf is self.f or not z.startswith('Root.') else z, n2
                nullable = d['type'][0] == 'union' and any(self.classify(m, tf, []) == 'null' for m in d['type'][1])
                return self.ref_name(tf, d), nullable
            return self.ref_name(tf, d), False
        return 'std.json.Value', False

    def is_upload(self, t):
        if t[0] == 'ref' and t[1] == 'Uploadable':
            return True
        if t[0] == 'array':
            return self.is_upload(t[1])
        return False

    def merged_struct(self, t, f, scope, depth, all_optional=True):
        mems = self.obj_members(t, f, scope)
        by = {}
        order = []
        for m, mf, ms in mems:
            z = self.field_type(m, mf, ms, depth + 1, force_optional=all_optional)
            if m['name'] not in by:
                by[m['name']] = [m, z]
                order.append(m['name'])
            else:
                if by[m['name']][0].get('doc') != m.get('doc'):
                    by[m['name']][0] = dict(by[m['name']][0], doc=[])
            if m['name'] in by and by[m['name']][1] != z:
                if by[m['name']][1].split(' = ')[0].lstrip('?') == z.split(' = ')[0].lstrip('?'):
                    by[m['name']][1] = z.split(' = ')[0] if z.startswith('?') else '?' + z.split(' = ')[0]
                    if not by[m['name']][1].endswith('= null'):
                        by[m['name']][1] = by[m['name']][1].split(' = ')[0] + ' = null'
                else:
                    by[m['name']][1] = '?std.json.Value = null'
        ind = '    ' * (depth + 1)
        lines = ['struct {']
        for n in order:
            m, z = by[n]
            for dl in m.get('doc', []):
                lines.append(ind + '    /// ' + dl if dl else ind + '    ///')
            lines.append(ind + '    %s: %s,' % (zid(n), z))
        lines.append(ind + '}')
        return '\n'.join(lines)

    def tagged_union(self, mem, f, scope, depth):
        """For request params: a union(enum) of named variant structs that
        serializes as the active variant, so each keeps its `type` literal."""
        refs = []
        for m in mem:
            if m[0] != 'ref':
                return None
            r = lookup(f, scope, m[1])
            if not r or r[1]['kind'] != 'interface':
                return None
            refs.append((m[1].split('.')[-1], self.ref_name(r[0], r[1])))
        names = [n for n, _ in refs]
        words = [re.findall(r'[A-Z]+(?![a-z])|[A-Z][a-z0-9]*|[a-z0-9]+', n) for n in names]
        pre = 0
        while all(len(w) > pre + 1 for w in words) and len(set(w[pre] for w in words)) == 1:
            pre += 1
        tags = ['_'.join(x.lower() for x in w[pre:]) for w in words]
        if len(set(tags)) != len(tags):
            tags = [snake(n) for n in names]
        ind = '    ' * (depth + 1)
        lines = ['union(enum) {']
        for tag, (_, ref) in zip(tags, refs):
            lines.append(ind + '    %s: %s,' % (zid(tag), ref))
        lines.append('')
        lines.append(ind + '    pub fn jsonStringify(self: @This(), jw: anytype) !void {')
        lines.append(ind + '        switch (self) {')
        lines.append(ind + '            inline else => |v| try jw.write(v),')
        lines.append(ind + '        }')
        lines.append(ind + '    }')
        lines.append(ind + '}')
        return '\n'.join(lines)

    def field_type(self, m, f, scope, depth, force_optional=False, params=False):
        z, nullable = self.type_of(m['type'], f, scope, m['name'], depth)
        lit = m['type'][0] == 'lit'
        if lit and not force_optional and not m['opt'] and not nullable:
            return '%s = "%s"' % (z, m['type'][1])
        if self.params_ctx and nullable and not force_optional:
            # Lets callers tell "leave out" (null) from "send null" (.null).
            if m['opt']:
                return '?common.Nullable(%s) = null' % z
            return 'common.Nullable(%s)' % z
        if m['opt'] or nullable or force_optional:
            return '?%s = null' % z
        return z

    def struct_body(self, mems, depth, children=None, exclude=(), qname=None):
        ind = '    ' * depth
        lines = ['struct {']
        hoisted = []
        taken = set(re.findall(r'pub const (\w+)', '\n'.join(children or [])))
        for m, mf, ms in mems:
            if m['name'] in exclude:
                continue
            for dl in m.get('doc', []):
                lines.append(ind + '    /// ' + dl if dl else ind + '    ///')
            z = self.field_type(m, mf, ms, depth + 1)
            # Give inline union structs a name so callers can refer to them.
            hm = re.match(r'^(\??)((?:\[\]const )*)(?:struct|union\(enum\)) \{', z)
            if qname and hm:
                name = ''.join(w.capitalize() for w in m['name'].split('_')) or 'Item'
                if hm.group(2):
                    name = name[:-1] if name.endswith('s') and len(name) > 1 else name + 'Item'
                while name in taken:
                    name += 'Variant'
                taken.add(name)
                st = z[len(hm.group(1)) + len(hm.group(2)):]
                tail = ''
                if st.endswith(' = null'):
                    st, tail = st[:-len(' = null')], ' = null'
                body_lines = st.split('\n')
                body_lines = [body_lines[0]] + [l[4:] if l.startswith('    ') else l for l in body_lines[1:]]
                hoisted.append(ind + '    pub const %s = %s;' % (zid(name), '\n'.join(body_lines)))
                z = hm.group(1) + hm.group(2) + qname + '.' + zid(name) + tail
            lines.append(ind + '    %s: %s,' % (zid(m['name']), z))
        for c in hoisted + list(children or []):
            lines.append('')
            lines.append(c)
        lines.append(ind + '}')
        return '\n'.join(lines)


PAGE_PARAMS = {
    'CursorPageParams': ['after', 'limit'],
    'ConversationCursorPageParams': ['after', 'limit'],
    'NextCursorPageParams': ['after', 'limit'],
    'TokenPageParams': ['page', 'limit'],
}


def base_members(g, f, scope, e):
    # Omit<X, 'a' | 'b'>: X's members minus the omitted keys.
    if e[0] == 'ref' and e[1] == 'Omit' and len(e[2]) == 2:
        k = e[2][1]
        keys = [x[1] for x in (k[1] if k[0] == 'union' else [k]) if x[0] == 'lit']
        return [x for x in base_members(g, f, scope, e[2][0]) if x[0]['name'] not in keys]
    if e[0] == 'ref' and e[1] in PAGE_PARAMS:
        return [({'name': n, 'opt': True, 'type': ('ref', 'number' if n == 'limit' else 'string', []), 'doc': []}, f, scope)
                for n in PAGE_PARAMS[e[1]]]
    if e[0] == 'ref':
        r = lookup(f, scope, e[1])
        if r and r[1]['kind'] == 'interface':
            return g.iface_members(r[0], r[1])
    return []


REFS = set()

# ---------------------------------------------------------------- classes
CALL = re.compile(r'this\._client\.(get|post|put|patch|delete|getAPIList)\(')


def snake(n):
    n = n.replace('ID', 'Id').replace('API', 'Api')
    s = re.sub(r'(?<!^)(?=[A-Z])', '_', n).lower()
    return s


def camel_lower(n):
    return n[0].lower() + n[1:]




def classes(f):
    res = []
    for m in re.finditer(r'(/\*\*(?:(?!\*/).)*\*/\s*)?export class (\w+) extends APIResource \{', f.src, re.S):
        start = m.end()
        # class body ends at "\n}\n"
        end = f.src.index('\n}\n', start)
        body = f.src[start:end]
        cls = {'name': m.group(2), 'doc': clean_doc(m.group(1).strip()) if m.group(1) else [], 'methods': [], 'subs': []}
        for sm in re.finditer(r'\n  (\w+): (\w+)\.(\w+) = new \w+\.\w+\(this\._client\);', body):
            imp = f.ns_imports.get(sm.group(2))
            cls['subs'].append((sm.group(1), imp, sm.group(3)))
        # methods: last definition (with body) for each name
        for mm in re.finditer(r'(\n  /\*\*(?:(?!\*/).)*\*/)?\n  (\w+)\(', body, re.S):
            name = mm.group(2)
            # signature until matching ')'
            i = mm.end()
            depth = 1
            while depth:
                c = body[i]
                depth += (c == '(') - (c == ')')
                i += 1
            sig = body[mm.end():i - 1]
            rest = body[i:]
            rm = re.match(r'\s*:\s*([^{;]+?)\s*(\{|;)', rest, re.S)
            if not rm or rm.group(2) != '{':
                continue
            ret = re.sub(r'\s+', '', rm.group(1))
            # method body: up to "\n  }"
            bstart = i + rm.end()
            bend = body.index('\n  }', bstart)
            mbody = body[bstart:bend]
            if '_client' not in mbody:
                continue
            doc = mm.group(1)
            cls['methods'].append(parse_method(name, sig, ret, mbody, clean_doc(doc.strip()) if doc else []))
        res.append(cls)
    return res


def parse_method(name, sig, ret, body, doc):
    m = {'name': name, 'doc': doc}
    # positional string args
    args = []
    for pm in re.finditer(r'(?:^|,)\s*(\w+)(\??)\s*:\s*([A-Za-z_][\w.]*)', re.sub(r'\s+', ' ', sig)):
        args.append((pm.group(1), pm.group(3), pm.group(2) == '?'))
    m['ids'] = [a[0] for a in args if a[1] == 'string']
    pt = [a for a in args if a[0] in ('params', 'body', 'query')]
    m['param_type'] = pt[0][1] if pt else None
    m['param_kind'] = pt[0][0] if pt else None
    m['param_optional'] = pt[0][2] if pt else False
    if m['param_kind'] == 'query' and m['param_type'] is None:
        pass
    # list query type: query?: Foo & ... form
    if m['param_type'] is None:
        qm = re.search(r'query\??:\s*\(?\s*(\w+Params)', sig) or re.search(r'query = query as (\w+Params)', body)
        if qm:
            m['param_type'] = qm.group(1)
            m['param_kind'] = 'query'
            m['param_optional'] = True
    cm = CALL.search(body)
    m['verb'] = cm.group(1)
    tail = body[cm.end():]
    pm = re.match(r"\s*(path`([^`]*)`|'([^']*)')", tail)
    m['path'] = pm.group(2) if pm.group(2) is not None else pm.group(3)
    m['path_vars'] = re.findall(r'\$\{(\w+)\}', m['path'])
    dm = re.search(r'const \{ ([^}]*) \} = params', body)
    m['destructured'] = []
    m['rest'] = None
    if dm:
        for x in dm.group(1).split(','):
            x = x.strip()
            if x.startswith('...'):
                m['rest'] = x[3:]
            elif x:
                m['destructured'].append(x)
    m['admin'] = 'adminAPIKeyAuth' in body
    m['binary'] = '__binaryResponse' in body
    m['multipart'] = 'multipart' in body.lower()
    m['method_override'] = re.search(r"method: '(\w+)'", body)
    pg = re.search(r'(\w+Page)<([\w.]+)>', body)
    m['page'] = pg.group(1) if pg else None
    m['page_item'] = pg.group(2) if pg else None
    rt = re.match(r'APIPromise<(.+)>$', ret)
    pp = re.match(r'PagePromise<[\w.]+,([\w.]+)>$', ret)
    if pp:
        m['page_item'] = pp.group(1)
        if not m['page']:
            m['page'] = 'CursorPage'
    m['ret'] = rt.group(1) if rt else None
    return m


# ---------------------------------------------------------------- emit
def doc_lines(doc, ind):
    return [ind + ('/// ' + l if l else '///') for l in doc]


EXCLUDE = {}  # (rel, qname) -> set(fields)
QUERY_PARAMS = set()  # top-level params names sent as query strings


def is_body_params(qname):
    top = qname.split('.')[0]
    return top.endswith('Params') and top not in QUERY_PARAMS


def emit_file(f):
    g = Gen(f)
    clss = classes(f)
    out = []
    # collect params exclusions from methods
    for c in clss:
        for m in c['methods']:
            if m['param_type']:
                r = lookup(f, [], m['param_type'])
                if r:
                    EXCLUDE.setdefault((r[0].rel, r[1]['qname']), set()).update(set(m['path_vars']) & set(m['destructured']))
                    if m['verb'] in ('get', 'delete') or (m['verb'] == 'getAPIList' and not m['method_override']):
                        QUERY_PARAMS.add(r[1]['qname'].split('.')[0])

    def emit_decls(decls, scope, depth):
        res = []
        for d in decls:
            if d['kind'] in ('interface', 'type'):
                g.params_ctx = is_body_params(d['qname'])
            if d['kind'] == 'interface':
                qn = d['qname']
                children = emit_decls(d.get('children', []), qn.split('.'), depth + 1) if d.get('children') else []
                g.params_ctx = is_body_params(qn)
                mems = g.iface_members(f, d)
                excl = EXCLUDE.get((f.rel, qn), set())
                body = g.struct_body(mems, depth, children, exclude=excl, qname='Root.' + '.'.join(zid(x) for x in qn.split('.')))
                res.append('\n'.join(doc_lines(d['doc'], '    ' * depth) + ['    ' * depth + 'pub const %s = %s;' % (zid(d['name']), body)]))
            elif d['kind'] == 'type':
                qn = d['qname']
                t = d['type']
                c = g.classify(t, f, scope)
                children = emit_decls(d.get('children', []), qn.split('.'), depth + 1) if d.get('children') else []
                g.params_ctx = is_body_params(qn)
                if c == 'obj' and children:
                    # union with nested namespace decls
                    z = None
                    if g.params_ctx and t[0] == 'union':
                        z = g.tagged_union([m for m in t[1] if g.classify(m, f, scope) != 'null'], f, scope, depth - 1)
                    if z is None:
                        z = g.merged_struct(t, f, scope, depth - 1)
                    z = z[:-1].rstrip()
                    z = z.rstrip('}').rstrip() + '\n\n' + '\n\n'.join(children) + '\n' + '    ' * depth + '}'
                else:
                    z, nullable = g.type_of(t, f, scope, None, depth - 1 if c == 'obj' else depth)
                    if children:
                        res += children
                res.append('\n'.join(doc_lines(d['doc'], '    ' * depth) + ['    ' * depth + 'pub const %s = %s;' % (zid(d['name']), z)]))
            elif d['kind'] == 'ns':
                q = '.'.join(scope + [d['name']])
                if f.syms.get(q, {}).get('kind') == 'ns' and q not in [x.get('qname') for x in decls if x['kind'] != 'ns']:
                    children = emit_decls(d['decls'], q.split('.'), depth + 1)
                    res.append('    ' * depth + 'pub const %s = struct {\n%s\n%s};' % (zid(d['name']), '\n\n'.join(children), '    ' * depth))
        return res

    type_decls = emit_decls(f.decls, [], 0)

    # resources
    res_out = []
    for c in clss:
        res_out.append(emit_class(g, f, c))
    return g, clss, type_decls, res_out


def zig_ret(g, f, m):
    if m['binary']:
        return None
    if m['page_item']:
        z, _ = g.type_of(('ref', m['page_item'], []), f, [])
        return 'common.List(%s)' % z
    z, _ = g.type_of(('ref', m['ret'], []), f, [])
    return z


def method_name(n):
    return zid(n)


def emit_class(g, f, c):
    lines = []
    lines += doc_lines(c['doc'], '')
    lines.append('pub const %s = struct {' % c['name'])
    lines.append('    client: *Client,')
    for (fname, imp, cname) in c['subs']:
        tf = FILES[imp]
        if tf is f:
            ref = cname
        else:
            alias = 'M_' + re.sub(r'\W', '_', zig_path(tf.rel)[:-4])
            g.imports[alias] = rel_import(f.rel, tf.rel)
            ref = alias + '.' + cname
        lines.append('')
        lines.append('    pub fn %s(self: %s) %s {' % (zid(fname), c['name'], ref))
        lines.append('        return .{ .client = self.client };')
        lines.append('    }')
    for m in c['methods']:
        lines.append('')
        lines += doc_lines(m['doc'], '    ')
        # args in path order
        args = []
        for v in m['path_vars']:
            args.append(snake(v))
        ptype = None
        has_params = False
        if m['param_type']:
            r = lookup(f, [], m['param_type'])
            if r and r[1]['kind'] == 'interface':
                mems = g.iface_members(r[0], r[1])
                excl = EXCLUDE.get((r[0].rel, r[1]['qname']), set())
                if any(x[0]['name'] not in excl for x in mems):
                    ptype = g.ref_name(r[0], r[1])
                    has_params = True
        sig = ['self: %s' % c['name']] + ['%s: []const u8' % a for a in args]
        if has_params:
            sig.append('params: %s' % ptype)
        sig.append('opts: Client.RequestOptions')
        ret = zig_ret(g, f, m)
        rtype = 'common.DownloadError![]u8' if m['binary'] else 'Client.Error!std.json.Parsed(%s)' % ret
        lines.append('    pub fn %s(%s) %s {' % (method_name(m['name']), ', '.join(sig), rtype))
        # path
        tmpl = re.sub(r'\$\{\w+\}', '{}', m['path'])
        if args:
            lines.append('        const path = try common.buildPath(self.client.gpa, "%s", .{ %s });' % (tmpl, ', '.join(args)))
            lines.append('        defer self.client.gpa.free(path);')
        else:
            lines.append('        const path = "%s";' % tmpl)
        o = 'opts'
        if m['admin']:
            lines.append('        const o = common.adminAuth(opts);')
            o = 'o'
        verb = m['verb']
        http = {'get': '.GET', 'post': '.POST', 'delete': '.DELETE', 'put': '.PUT', 'patch': '.PATCH'}.get(verb)
        if verb == 'getAPIList':
            http = '.' + m['method_override'].group(1).upper() if m['method_override'] else '.GET'
        if m['binary']:
            lines.append('        return common.getBytes(self.client, path, %s);' % o)
        elif has_params and m['multipart']:
            lines.append('        return common.postMultipart(%s, self.client, path, params, %s);' % (ret, o))
        elif has_params and http in ('.GET', '.DELETE'):
            lines.append('        const full = try common.withQuery(self.client.gpa, path, params);')
            lines.append('        defer self.client.gpa.free(full);')
            lines.append('        return self.client.request(%s, %s, full, null, %s);' % (ret, http, o))
        elif has_params:
            lines.append('        return self.client.post(%s, path, params, %s);' % (ret, o))
        else:
            lines.append('        return self.client.request(%s, %s, path, null, %s);' % (ret, http, o))
        lines.append('    }')
    lines.append('};')
    return '\n'.join(lines)


HEADER = '''//! Generated from openai-node `src/resources/%s`.
//! Do not edit by hand: regenerate with `tools/gen_resources.py`.

const std = @import("std");
const Client = @import("%s");
const common = @import("%s");
const Root = @This();
'''


def main():
    written = []
    results = {}
    for rel, f in FILES.items():
        if rel == 'shared.ts':
            continue
        results[rel] = emit_file(f)
    # shared.ts: emit only referenced decls (and what they reference)
    sf = FILES['shared.ts']
    g = Gen(sf)
    needed = set(q for (r, q) in REFS if r == 'shared.ts')
    shared_out = []
    done = set()
    while needed - done:
        q = sorted(needed - done)[0]
        done.add(q)
        d = sf.syms[q]
        before = set(REFS)
        if d['kind'] == 'interface':
            body = g.struct_body(g.iface_members(sf, d), 0, qname='Root.' + zid(d['name']))
            shared_out.append('\n'.join(doc_lines(d['doc'], '') + ['pub const %s = %s;' % (zid(d['name']), body)]))
        else:
            z, _ = g.type_of(d['type'], sf, [], None, 0)
            shared_out.append('\n'.join(doc_lines(d['doc'], '') + ['pub const %s = %s;' % (zid(d['name']), z)]))
        needed |= set(q for (r, q) in REFS - before if r == 'shared.ts')
    results['shared.ts'] = (g, [], shared_out, [])

    for rel, (g, clss, types, res) in results.items():
        zp = zig_path(rel)
        if rel == 'shared.ts':
            zp = 'decisions_shared.zig'
        depth = zp.count('/')
        up = '../' * (depth + 1)
        hdr = HEADER % (rel, up + 'Client.zig', '../' * depth + 'resource_util.zig' if depth else 'resource_util.zig')
        imps = ''.join('const %s = @import("%s");\n' % (a, p if 'shared' not in p else p.replace('shared.zig', 'decisions_shared.zig')) for a, p in sorted(g.imports.items()))
        body = hdr + imps + '\n' + '\n\n'.join(res + types) + '\n'
        body = body.replace('Root.Root', 'Root')
        path = os.path.join(OUT, zp)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w').write(body)
        written.append(zp)
    print('\n'.join(sorted(written)))


main()

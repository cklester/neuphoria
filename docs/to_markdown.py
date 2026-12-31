"""Converts the old manual (Creole, in docs/) to Markdown, in manual/.

    python docs/to_markdown.py

Written for one use: it goes when docs/ goes. The words stay as they are; only the
markup changes. What it cannot settle goes to stderr.

A link to something in the manual is a reference link, [equal], and the lines that say
where each one leads are at the end of the page.
"""
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'manual')

# old file -> its pages, one for each %%output line that starts one (None: same page goes on)
PAGES = [
    ('welcome', ['overview', 'introduction']),
    ('installing', ['installing', 'configuration']),
    ('newcomers', ['newcomers']),
    ('using_euphoria', ['using/examples', 'using/creating-programs', 'using/editing',
                        'using/distributing', 'using/command-line']),
    ('packages', ['using/packages']),
    ('refman_2', ['language/definition', 'language/declarations', 'language/assignment',
                  'language/branching', 'language/loops', 'language/flow-control',
                  'language/short-circuit', 'language/top-level']),
    ('text', ['language/text']),
    ('keywords', ['language/keywords']),
    ('builtins', ['language/builtins']),
    ('syntax', ['language/syntax']),
    ('unsupported', ['language/unsupported']),
    ('internals', ['internals']),
    ('debug', ['guides/debugging']),
    ('e2c', ['guides/translator']),
    ('web', ['guides/web']),
    ('dynamic', ['guides/functions-as-values']),
    ('tasking', ['guides/multitasking']),
    ('database', ['guides/database']),
    ('preproc', ['guides/preprocessor']),
    ('trouble', ['guides/troubleshooting']),
    ('platform', ['guides/platforms']),
    ('perform', ['guides/performance']),
    ('eutest', ['tools/eutest']),
    ('edx', ['tools/edx']),
    ('dis', ['tools/disassembler']),
    ('eudist', ['tools/eudist']),
    ('licensing', ['licensing']),
    ('credits', ['credits']),
]
WIKI = {'wiki': 'https://openeuphoria.org/wiki/view/%s.wc',
        'ticket': 'https://openeuphoria.org/ticket/%s.wc'}

def warn(*a):
    print(*a, file=sys.stderr)

def norm(name):
    return re.sub(r'\s+', ' ', name.strip().strip(':')).lower()

# ---------------------------------------------------------------- inline markup

LB = '\x01'          # a literal [ in the text: escaped later, if it would make a link

class Page:
    def __init__(self, path, source):
        self.path, self.source = path, source
        self.lines, self.targets, self.links = [], {}, []
        self.slugs, self.title, self.last_slug = {}, None, None

def esc(text, bol=False):
    """Plain text as Markdown."""
    text = text.replace('\\', '\\\\').replace('`', '\\`')
    text = re.sub(r'(?<!\s)\*|\*(?!\s|$)', r'\\*', text)
    text = re.sub(r'(?<![A-Za-z0-9])_|_(?![A-Za-z0-9])', r'\\_', text)
    text = re.sub(r'<(?=[A-Za-z/!?])', r'\\<', text)
    text = re.sub(r'&(?=#?\w+;)', r'\\&', text)
    text = text.replace('~~', '\\~~').replace('[', LB)
    return text

def code(text, table=False):
    if not text.strip():
        return text
    if table:
        text = text.replace('|', '\\|')
    runs = [len(r) for r in re.findall('`+', text)]
    n = 1
    while n in runs:
        n += 1
    pad = ' ' if text[0] == '`' or text[-1] == '`' else ''
    return '`' * n + pad + text + pad + '`' * n

URL = re.compile(r'(?:https?|ftp|irc)://[^\s<>|\]]*[^\s<>|\].,;:)!?\'"*]')

def find_close(s, i, mark):
    """Where the closing mark is, past anything that is protected."""
    while i < len(s):
        if s[i] == '~':
            i += 2
        elif s.startswith('{{{', i) and s.find('}}}', i) >= 0:
            i = s.find('}}}', i) + 3
        elif s.startswith('[[', i) and s.find(']]', i) >= 0 and mark != ']]':
            i = s.find(']]', i) + 2
        elif s.startswith(mark, i):
            if mark == '//' and s[i-1:i] == ':':
                i += 2
                continue
            while mark in ('##', '**') and s.startswith(mark[0], i + 2) and mark == '**':
                i += 1
            return i
        elif mark != '##' and s.startswith('##', i):
            j = find_close(s, i + 2, '##')
            i = j + 2 if j >= 0 else i + 2
        else:
            i += 1
    return -1

def plain_code(s):
    """What stands in ##...##: pieces of code, and links."""
    out, i, buf = [], 0, ''
    while i < len(s):
        if s[i] == '~' and i + 1 < len(s) and not s[i+1].isspace():
            buf += s[i+1]; i += 2
        elif s.startswith('{{{', i) and s.find('}}}', i) >= 0:
            j = s.find('}}}', i); buf += s[i+3:j]; i = j + 3
        elif s.startswith('[[', i) and s.find(']]', i) >= 0 and re.match(r'\[\[(:|[^\[\]]*->|http)', s[i:]):
            j = s.find(']]', i)
            out.append(('c', buf)); buf = ''
            out.append(('l', s[i+2:j])); i = j + 2
        elif s.startswith('//', i) or s.startswith('**', i):
            j = s.find(s[i:i+2], i + 2)
            if j > 0 and s[i-1:i] != ':' and j > i + 2:
                buf += plain_text(s[i+2:j]); i = j + 2
            elif s.startswith('**', i) and j < 0:
                i += 2
            else:
                buf += s[i:i+2]; i += 2
        else:
            buf += s[i]; i += 1
    out.append(('c', buf))
    return out

def plain_text(s):
    return ''.join(t for k, t in plain_code(s))

def link_parts(body):
    """[[...]] -> (text, kind, target)"""
    body = body.strip()
    m = re.match(r'^(.*?)\s*->\s*:?(.+)$', body)
    if m:
        kind = 'url' if re.match(r'^(https?|irc|ftp)://', m.group(2)) else 'in'
        return m.group(1).lstrip(':').strip(), kind, m.group(2).strip()
    if re.match(r'^(https?|irc|ftp)://', body):
        u, _, t = body.partition('|')
        return t.strip() or u.strip(), 'url', u.strip()
    m = re.match(r'^(wiki|ticket):([^|]*)(?:\|(.*))?$', body)
    if m:
        return (m.group(3) or m.group(2)).strip(), 'url', WIKI[m.group(1)] % m.group(2)
    if body.startswith(':'):
        m = re.match(r'^:(.+?)\s*"(.*)"$', body)
        if m and '|' not in body:
            return m.group(2), 'in', m.group(1)
        t, _, text = body[1:].partition('|')
        text = text.strip()
        if len(text) > 1 and text[0] == text[-1] == '"':
            text = text[1:-1].strip()
        return text or t.split(':')[-1].strip(), 'in', t
    t, bar, target = body.partition('|')
    if bar and target.startswith(':'):
        return t.strip(), 'in', target[1:]
    return None

def make_link(body, page, as_code=False, table=False):
    parts = link_parts(body)
    if parts is None:
        warn(page.source, 'not a link:', body)
        return LB + LB + esc(body) + ']]'
    text, kind, target = parts
    shown = code(text, table) if as_code else inline(text, page, table)
    if kind == 'url':
        return '<%s>' % target if text == target else '[%s](%s)' % (shown, target)
    page.links.append((shown, norm(target)))
    return '\x02%d\x03' % (len(page.links) - 1)

def inline(s, page, table=False):
    out, i, buf = [], 0, ''
    def flush():
        nonlocal buf
        if buf:
            out.append(esc(buf)); buf = ''
    while i < len(s):
        two = s[i:i+2]
        if s[i] == '~' and i + 1 < len(s) and not s[i+1].isspace():
            buf += s[i+1]; i += 2
            if two == '~-':                       # ~-- is a dash
                while i < len(s) and s[i] == '-':
                    buf += '-'; i += 1
            continue
        if s.startswith('{{{', i) and s.find('}}}', i) >= 0:
            j = s.find('}}}', i); body = s[i+3:j]; flush()
            out.append(esc(body) if re.match(r'^(Programming Windows|C/C\+\+)$', body) else code(body, table))
            i = j + 3; continue
        if two == '[[' and s.find(']]', i) >= 0:
            j = s.find(']]', i); flush()
            out.append(make_link(s[i+2:j], page, table=table)); i = j + 2; continue
        if two == '##':
            j = find_close(s, i + 2, '##')
            if j >= 0:
                flush()
                for k, t in plain_code(s[i+2:j]):
                    if k == 'l':
                        out.append(make_link(t, page, True, table))
                    else:
                        lead, trail = t[:len(t)-len(t.lstrip())], t[len(t.rstrip()):]
                        t = re.sub(r'\s*\n\s*', ' ', t.strip())
                        for n, piece in enumerate(t.split('\\\\ ') if '\\\\ ' in t else [t]):
                            out.append(('<br>' if n else (' ' if lead else '')) + code(piece.strip() if n else piece, table))
                        out.append(' ' if trail else '')
                i = j + 2; continue
        if two in ('**', '//') and not (two == '//' and s[i-1:i] == ':'):
            j = find_close(s, i + 2, two)
            if j > i + 2:
                body = s[i+2:j]; flush()
                lead, trail = body[:len(body)-len(body.lstrip())], body[len(body.rstrip()):]
                mark = '**' if two == '**' else '*'
                md = inline(body.strip(), page, table)
                if md:
                    out.append(lead + mark + md + mark + trail)
                i = j + 2; continue
            if two == '**':
                warn(page.source, 'lone **:', s[max(0, i-30):i+40].replace('\n', ' '))
        if two == '\\\\' and (i + 2 >= len(s) or s[i+2] != '\\'):
            flush()
            i += 2
            if table:
                out.append('<br>')
                while i < len(s) and s[i].isspace(): i += 1
            else:
                while i < len(s) and s[i] in ' \t': i += 1
                rest = s[i:].strip()
                if rest:
                    out.append('\\\n')
                    if s[i:i+1] == '\n': i += 1
            continue
        if two == '^^' and s.find('^^', i + 2) > 0:
            j = s.find('^^', i + 2); flush()
            out.append('<sup>%s</sup>' % s[i+2:j]); i = j + 2; continue
        m = URL.match(s, i)
        if m and s[i-1:i].isalnum() is False:
            flush(); out.append(m.group(0)); i = m.end(); continue
        m = re.compile(r'@\[([^\]|]*)(\|?)([^\]]*)\]').match(s, i)
        if m:
            flush()
            shown = m.group(3) if m.group(2) else esc(m.group(1))
            out.append(anchor(m.group(1), page) + shown); i = m.end()
            while s[i:i+1] == ' ' : i += 1
            continue
        buf += s[i]; i += 1
    flush()
    return ''.join(out)

def slug_of(text):
    text = re.sub(r'[^\w\- ]', '', text.lower())
    return text.strip().replace(' ', '-')

def anchor(name, page):
    s = slug_of(name.strip(':').split(':')[-1]) or 'here'
    s = s.replace('_', '-')
    page.targets.setdefault(norm(name), s)
    return '<a id="%s"></a>' % s

# ---------------------------------------------------------------- blocks

FENCE_END = {'<eucode>': '</eucode>', '{{{': '}}}'}

def fence(body, lang):
    while body and not body[0].strip(): body.pop(0)
    while body and not body[-1].strip(): body.pop()
    body = [l.rstrip().expandtabs(4) for l in body]
    longest = max([2] + [len(r) for l in body for r in re.findall('^`{3,}', l.strip())])
    return ['`' * (longest + 1) + lang] + body + ['`' * (longest + 1)]

def guard(line):
    """A line of a paragraph that Markdown would take for something else."""
    if re.match(r'^\d+[.)](\s|$)', line):
        return re.sub(r'^(\d+)([.)])', r'\1\\\2', line)
    if re.match(r'^([-+*](\s|$)|#{1,6}(\s|$)|>|=+\s*$|-{2,}\s*$)', line):
        return '\\' + line
    return line

def para(text, page):
    md = inline(text, page).strip()
    # two line breaks or more in a row make a new paragraph
    md = re.sub(r'\\\n(?:[ \t]*\\\n)+', '\n\n', md)
    lines = [guard(l.strip()) for l in md.split('\n')]
    return [l for k, l in enumerate(lines) if l or (k and lines[k-1])]

def cells_of(row):
    """Splits a table row at each | that is not protected."""
    cells, cur, i = [], '', 0
    row = row.strip()
    if row.startswith('||'):
        row = '|=' + row[2:].replace('||', '|=').rstrip('= ')
    row = row[1:] if row.startswith('|') else row
    while i < len(row):
        if row[i] == '~' and i + 1 < len(row):
            cur += row[i:i+2]; i += 2
        elif row.startswith('{{{', i) and row.find('}}}', i) > 0:
            j = row.find('}}}', i) + 3; cur += row[i:j]; i = j
        elif row.startswith('[[', i) and row.find(']]', i) > 0:
            j = row.find(']]', i) + 2; cur += row[i:j]; i = j
        elif row[i] == '|':
            cells.append(cur); cur = ''; i += 1
        else:
            cur += row[i]; i += 1
    if cur.strip():
        cells.append(cur)
    return cells

def table(rows, page):
    parsed = [cells_of(r) for r in rows]
    width = max(len(r) for r in parsed)
    head = any(c.strip().startswith('=') for c in parsed[0])
    if head:
        parsed[0] = [re.sub(r'^\s*=', '', c) for c in parsed[0]]
    def row(cs):
        cs = [inline(c.strip(), page, True).replace('\n', ' ') for c in cs]
        cs = [re.sub(r'\s+', ' ', re.sub(r'(<br>\s*)+$', '', c)).strip() for c in cs]
        return '| ' + ' | '.join(cs + [''] * (width - len(cs))) + ' |'
    lines = [row(parsed[0]) if head else '|' + '   |' * width, '|' + ' --- |' * width]
    return lines + [row(r) for r in parsed[1 if head else 0:] if any(c.strip() for c in r)]

ITEM = re.compile(r'^\s*(\*+|#+)\s+(?=\S)')

def is_item(line, in_list=False):
    m = ITEM.match(line)
    if not m: return None
    if len(m.group(1)) > 1 and not in_list: return None
    return m

def starts_block(line, in_list=False):
    s = line.strip()
    return (not s or s in ('<eucode>', '{{{', '----', '::') or line.startswith(('=', '%%', '!!', '|', ':<<'))
            or re.match(r'^@\[[^\]]*\]\s*(@\[[^\]]*\]\s*)*$', s) or re.match(r'^[;>]', line)
            or (s.startswith('{{{') and '}}}' not in s) or s == '<'
            or bool(is_item(line, in_list)))

def convert(lines, page):
    out, pending, i, n = page.lines, [], 0, len(lines)

    def emit(block):
        nonlocal pending
        if pending:
            for a in pending: out.append(anchor(a, page))
            pending = []
            out.append('')
        out.extend(block); out.append('')

    def read_fence(i):
        s = lines[i].strip()
        if s.startswith('<eucode>'):
            end, lang, first = '</eucode>', 'euphoria', s[8:]
        else:
            end, lang, first = '}}}', '', s[3:]
        body = [first] if first.strip() else []
        i += 1
        while i < n and end not in lines[i]:
            body.append(lines[i]); i += 1
        if i < n:
            last = lines[i].split(end)[0]
            if last.strip(): body.append(last)
        else:
            warn(page.source, 'no end for', s)
        if any(l.startswith('<internal>') for l in body):
            lang = 'c'; body = [l.replace('<internal> ', '') for l in body]
        return fence(body, lang), i + 1

    def opens_fence(l):
        s = l.strip()
        return s.startswith('<eucode>') or (s.startswith('{{{') and '}}}' not in s)

    def gather(i, in_list=False):
        """The text from here to the end of the paragraph."""
        text = []
        while i < n and not starts_block(lines[i], in_list) and not opens_fence(lines[i]):
            text.append(lines[i].strip()); i += 1
        return text, i

    while i < n:
        line = lines[i]; s = line.strip()
        if not s or line.startswith(('%%', '!!')) or re.match(r'^:?<<', s) or s in ('<', '\\\\'):
            i += 1; continue
        m = re.match(r'^\s*(=+)\s*(.*?)\s*=*\s*$', line)
        if m and m.group(2) and line.lstrip().startswith('=='):
            level = max(1, len(m.group(1)) - 1)
            title = ' '.join(inline(m.group(2), page).split())
            bare = re.sub(r'[*`\\]', '', re.sub(r'\x02(\d+)\x03', lambda k: page.links[int(k.group(1))][0], title)).replace(LB, '[')
            sl = slug_of(bare); k = page.slugs.get(sl, -1) + 1; page.slugs[sl] = k
            if k: sl += '-%d' % k
            page.last_slug = sl
            if level == 1 and page.title is None:
                page.title = bare
            page.targets.setdefault(norm(re.sub(r'[*#~]', '', m.group(2))), sl)
            page.targets.setdefault(norm(bare), sl)
            for a in pending: page.targets[norm(a)] = sl
            pending = []
            out.extend(['#' * level + ' ' + title, ''])
            i += 1; continue
        if re.match(r'^(@\[[^\]]*\]\s*)+$', s):
            names = [a.split('|')[0] for a in re.findall(r'@\[([^\]]*)\]', s)]
            # just under a heading: the heading is the target
            back = [l for l in out if l]
            if back and back[-1].startswith('#') and not back[-1].startswith('#!'):
                for a in names: page.targets[norm(a)] = page.last_slug
            else:
                pending += names
            i += 1; continue
        if opens_fence(line):
            b, i = read_fence(i); emit(b); continue
        if s == '----':
            emit(['---']); i += 1; continue
        if s == '::':
            i += 1; body = []
            while i < n and lines[i].strip():
                body.append(lines[i]); i += 1
            emit(fence(body, '')); continue
        if s == '>':
            i += 1; continue
        if line.startswith('>'):
            body = []
            while i < n and lines[i].startswith('>') and lines[i].strip() != '>':
                m = re.match(r'^(>+)(.*)$', lines[i].rstrip())
                t = re.sub(r'\*\*|##|//', '', m.group(2))
                body.append('    ' * (len(m.group(1)) - 1) + t.strip()); i += 1
            emit(fence(body, '')); continue
        if s.startswith('|'):
            rows = []
            while i < n and lines[i].strip():
                if lines[i].lstrip().startswith('|'): rows.append(lines[i].strip())
                elif starts_block(lines[i]) : break
                else: rows[-1] += '\n' + lines[i].strip()
                i += 1
            emit(table(rows, page)); continue
        if line.startswith(';'):
            j = i + 1
            while j < n and lines[j].strip() and not re.match(r'^[:;](?!<)', lines[j]): j += 1
            term = ' '.join(l.strip() for l in lines[i:j]).lstrip(';').strip()
            if j < n and re.match(r'^:', lines[j]):
                text = [lines[j][1:].strip()]; j += 1
                more, j = gather(j)
                text += more
            elif j < n and lines[j].startswith(';'):   # ; where a : was meant
                text = []
                while j < n and lines[j].startswith(';'):
                    text.append(lines[j][1:].strip()); j += 1
                    more, j = gather(j)
                    text += more
            else:
                text = []
            note = re.match(r'^(\*\*)?(Performance |)?(Note|Tip|Anecdote)', term) is not None
            if note:
                name = term.replace('*', '').replace('~', '').rstrip(': .')
                emit(para('**%s:** ' % name + '\n'.join(text), page))
            else:
                tm = inline(term.rstrip(': ') if term.endswith('##:') else term, page).strip()
                if '`' not in tm and not tm.startswith('**'): tm = '**%s**' % tm
                body = para('\n'.join(text), page)
                block = ['- ' + tm.replace('\n', '<br>') + '\\'] + ['  ' + l for l in body]
                if j < n and is_item(lines[j]):            # a list inside the entry
                    inner = []
                    j = do_list(j, lines, page, inner.extend, gather, read_fence, opens_fence)
                    block += [''] + ['  ' + l for l in inner]
                emit(block)
            i = j; continue
        if re.match(r'^:(?=\S)', line):
            text = [s[1:]]; i += 1
            more, i = gather(i)
            emit(para('\n'.join(text + more), page)); continue
        if is_item(line):
            i = do_list(i, lines, page, emit, gather, read_fence, opens_fence); continue
        text, j = gather(i)
        if j == i:
            warn(page.source, 'stuck at', repr(line)); text = [s]; j = i + 1
        i = j
        emit(para('\n'.join(text), page))

def do_list(i, lines, page, emit, gather, read_fence, opens_fence):
    n, block, count = len(lines), [], {}
    kind = is_item(lines[i]).group(1)[0]
    ordered = kind == '#'
    while i < n:
        m = is_item(lines[i], True)
        if not m or (len(m.group(1)) == 1 and m.group(1)[0] != kind): break
        depth = len(m.group(1))
        count[depth] = count.get(depth, 0) + 1
        for d in [d for d in count if d > depth]: del count[d]
        mark = '%d. ' % count[depth] if m.group(1)[-1] == '#' else '- '
        base = '   ' if ordered else '  '
        ind = base * (depth - 1)
        text = [lines[i][m.end():].strip()]
        more, i = gather(i + 1, True)
        body = para('\n'.join(text + more), page)
        block.append(ind + mark + body[0])
        block += [ind + ' ' * len(mark) + l for l in body[1:]]
        # code or text that belongs to this item: another item of the list follows it
        while True:
            j = i
            while j < n and not lines[j].strip(): j += 1
            if j < n and opens_fence(lines[j]):
                f, k = read_fence(j)
                q = k
                while q < n and not lines[q].strip(): q += 1
                nxt = is_item(lines[q], True) if q < n else None
                if j == i or (nxt and nxt.group(1)[0] == kind):
                    block.append('')
                    block += [(ind + ' ' * len(mark) + l).rstrip() for l in f] + ['']
                    i = k; continue
            nxt = is_item(lines[j], True) if j < n else None
            if j > i and nxt and nxt.group(1)[0] == kind:
                i = j
            break
    while block and not block[-1]: block.pop()
    emit(block)
    return i

# ---------------------------------------------------------------- the library, for links

def library():
    """Names that the comments of the include files describe -> the file."""
    found = {}
    af = open(os.path.join(HERE, 'manual.af'), encoding='utf-8').read()
    for f in re.findall(r'^\.\./(include/\S+)', af, re.M):
        src = open(os.path.join(ROOT, f), encoding='utf-8', errors='replace').read().replace('\r', '')
        def add(name, rank):
            name = norm(name)
            if name and (name not in found or rank < found[name][0]): found[name] = (rank, f)
        for m in re.finditer(r'^--\s*@\[([^\]|]*)', src, re.M): add(m.group(1), 0)
        for m in re.finditer(r'^--\s*(?:Signature:\s*\n--\s*)?<built-in>\s*(?:function|procedure|type)\s+([\w#?]+)', src, re.M): add(m.group(1), 0)
        for m in re.finditer(r'^--\*\*.*\n(?:--.*\n|\s*\n)*?(?:public |global |export |override )*(?:function|procedure|type)\s+(\w+)', src, re.M): add(m.group(1), 1)
        for m in re.finditer(r'^(?:public|global)\s+(?:function|procedure|type|constant|enum(?: type)?|integer|atom|sequence)\s+(\w+)', src, re.M): add(m.group(1), 2)
        for m in re.finditer(r'^--\s*=+\s*(.*?)\s*=*\s*$', src, re.M): add(re.sub(r'[*#~]', '', m.group(1)), 3)
        add(f.replace('include/', ''), 4)
    return {k: v[1] for k, v in found.items()}

# ---------------------------------------------------------------- all of it

def main():
    pages = []
    for name, paths in PAGES:
        text = open(os.path.join(HERE, name + '.txt'), encoding='utf-8').read().replace('\r', '')
        parts = re.split(r'^%%output=.*$', text, flags=re.M)
        if not parts[0].strip(): parts = parts[1:]
        if len(parts) != len(paths): warn(name, 'has', len(parts), 'parts, not', len(paths))
        for path, part in zip(paths, parts):
            page = Page(path, name)
            convert(part.split('\n'), page)
            pages.append(page)
    everywhere, lib = {}, library()
    for p in pages:
        for k, v in p.targets.items():
            everywhere.setdefault(k, []).append((p, v))
    titles = {norm(p.title): p for p in pages}
    missing = []
    for p in pages:
        up = '../' * p.path.count('/')
        def where(target):
            to = SPECIAL.get(target) or (SPECIAL_KEYWORDS.get(target) if p.source == 'keywords' else None)
            if to: return os.path.relpath(to, os.path.dirname(p.path) or '.').replace('\\', '/')
            if target in p.targets: return '#' + p.targets[target]
            if target in titles: q, a = titles[target], None
            elif target in everywhere:
                if len(everywhere[target]) > 1:
                    warn(p.path, 'ambiguous:', target, [q.path for q, a in everywhere[target]])
                q, a = everywhere[target][0]
            elif target in lib: return up + '../' + lib[target]
            elif target.split(':')[-1] in lib: return up + '../' + lib[target.split(':')[-1]]
            else:
                missing.append((p.source, target)); return None
            rel = os.path.relpath(q.path + '.md', os.path.dirname(p.path) or '.').replace('\\', '/')
            return rel + ('#' + a if a and a != slug_of(q.title) else '')
        defs = {}
        def put(m):
            shown, target = p.links[int(m.group(1))]
            to = where(target)
            if to is None: return shown
            label = shown.lower()
            if defs.get(label, to) == to and not re.search(r'[\[\]\n]', shown):
                defs[label] = to; keep.setdefault(label, shown)
                # [name]( would be another kind of link
                return '[%s]' % shown + ('[]' if m.string[m.end():m.end() + 1] in ('(', '[') and m.end() < len(m.string) else '')
            return '[%s](%s)' % (shown, to)
        keep = {}
        body = '\n'.join(p.lines)
        body = re.sub('\x02(\\d+)\x03', put, body)
        def bracket(m):
            rest = body[m.end():m.end() + 80]
            word = re.match(r'([^\]\n]*)\](.?)', rest)
            if word and (word.group(1).lower() in defs or word.group(2) in ('(', '[') and word.group(2)
                         or word.group(1) in (' ', 'x')):
                return '\\['
            return '['
        body = re.sub(LB, bracket, body)
        body = re.sub(r'(?m)[ \t]+$', '', body)
        body = re.sub(r'\n{3,}', '\n\n', body).strip() + '\n'
        if defs:
            body += '\n' + '\n'.join('[%s]: %s' % (keep[k], defs[k]) for k in sorted(defs)) + '\n'
        for old, new in PATCHES.get(p.path, []):
            if body.count(old) != 1: warn(p.path, 'patch found', body.count(old), 'times:', old[:60])
            body = body.replace(old, new)
        dest = os.path.join(OUT, p.path + '.md')
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, 'w', encoding='utf-8', newline='\n') as f: f.write(body)
    for m in sorted(set(missing)): warn('no target:', *m)
    print(len(pages), 'pages;', sum(len(p.links) for p in pages), 'links;', len(set(missing)), 'without a target')

# link targets whose names lead nowhere by themselves
SPECIAL = {
    'types': 'language/declarations.md#types',
    'predefined types': 'language/definition.md#objects',
    'with/without warning': 'language/top-level.md#with--without-warning',
    'language reference': 'README.md#the-language',
    'api reference': 'README.md#the-library',
    'toc': 'README.md',
    'sockets': '../include/std/socket.e',
    'multitasking': 'guides/multitasking.md',
    'euphoria to c translator': 'guides/translator.md',
}
SPECIAL['"euphoria to c translator"'] = SPECIAL['euphoria to c translator']
D, T, S, F = ('language/%s.md#' % x for x in ('declarations', 'top-level', 'syntax', 'flow-control'))
SPECIAL_KEYWORDS = {
    'and': 'language/definition.md#logical-operators', 'or': 'language/definition.md#logical-operators',
    'not': 'language/definition.md#logical-operators', 'xor': 'language/definition.md#logical-operators',
    'constant': D + 'constants', 'function': D + 'functions', 'procedure': D + 'procedures', 'type': D + 'types',
    'export': D + 'defining-the-scope-of-an-identifier', 'global': D + 'defining-the-scope-of-an-identifier',
    'public': D + 'defining-the-scope-of-an-identifier',
    'label': F + 'header-labels', 'until': 'language/loops.md#loop-until-statement',
    'with': T + 'with--without', 'without': T + 'with--without',
}
# a page -> [(text, better text)], after the conversion
PATCHES = {
    'guides/platforms': [('version of*Windows*', 'version of *Windows*'), ('which **.**dll file', 'which .dll file')],
    'guides/performance': [('x = 9.9\\\\\\\\\\', 'x = 9.9\\')],
    'tools/edx': [('on *Unix*is', 'on *Unix* is')],
}

if __name__ == '__main__':
    main()

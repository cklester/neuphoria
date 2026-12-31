"""Checks manual/ against docs/: the same words in the same order, the same code, and
links that lead somewhere. Rendered with pandoc's reader of GitHub's Markdown, so that
what is compared is what a reader sees.

    python docs/check_markdown.py [-v]
"""
import difflib, html, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import to_markdown as tm

def words(t): return re.findall(r'\w+|[^\w\s]', t)

def render(path, to):
    return subprocess.run(['pandoc', '-f', 'gfm', '-t', to, '--wrap=none', '--syntax-highlighting=none', path],
                          capture_output=True, encoding='utf-8', check=True).stdout

def old_text(src):
    """The words of the Creole text, by a cruder way than the converter's."""
    src = re.sub(r'(?m)^(%%|!!|:?<<).*$', '', src)
    hold = []
    def keep(m):
        hold.append(m.group(1)); return '\x05%d\x06' % (len(hold) - 1)
    src = re.sub(r'(?s)<eucode>(.*?)</eucode>', keep, src)
    src = re.sub(r'(?s)\{\{\{(.*?)\}\}\}', keep, src)
    def link(m):
        p = tm.link_parts(m.group(1)); return p[0] if p else m.group(0)
    src = re.sub(r'\[\[((?::|https?:|irc:|wiki:|ticket:|\*\*DOS|\? ->)[^\[\]]*)\]\]', link, src)
    src = re.sub(r'@\[[^\]|]*\|?([^\]]*)\]', r'\1', src)
    src = re.sub(r'(?m)^\s*(\*+|#+)\s+', '', src)
    src = re.sub(r'(?m)^=+\s*(.*?)\s*=*\s*$', r'\1', src)
    src = re.sub(r'\x05(\d+)\x06', lambda m: hold[int(m.group(1))], src)
    return src

# marks that Creole and the page do not have to agree on
LOOSE = set('*#/~|=\\^<>:;_-{}[]')

def compare(name, paths):
    src = open(os.path.join(tm.HERE, name + '.txt'), encoding='utf-8').read().replace('\r', '')
    pages = [os.path.join(tm.OUT, p + '.md') for p in paths]
    htm = '\n'.join(render(p, 'html') for p in pages)
    new = html.unescape(re.sub(r'<[^>]+>', ' ', re.sub(r'</?(code|em|strong|a|sup|span)\b[^>]*>', '', htm)))
    new = new.replace('<internal>', '')
    a = [w for w in words(old_text(src).replace('<internal>', '')) if w not in LOOSE]
    b = [w for w in words(new) if w not in LOOSE]
    diffs = []
    for op, i, j, k, l in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op != 'equal':
            diffs.append('%s | old: %s | new: %s' % (' '.join(a[max(0, i-4):i]), ' '.join(a[i:j])[:90], ' '.join(b[k:l])[:90]))
    # code blocks: the same lines, blanks and all
    want = [l.rstrip().expandtabs(4) for l in '\n'.join(re.findall(r'(?s)<eucode>(.*?)</eucode>', src)).replace('<internal> ', '').split('\n') if l.strip()]
    got = []
    for p in pages: got += code_lines(open(p, encoding='utf-8').read())
    have = {}
    for l in got: have[l] = have.get(l, 0) + 1
    lost = []
    for l in want:
        if have.get(l, 0): have[l] -= 1
        else: lost.append(l)
    # marks that were left over in the text
    prose = re.sub(r'(?s)<(pre|code)\b.*?</\1>', ' ', htm)
    prose = html.unescape(re.sub(r'<[^>]+>', '', prose))
    left = [m.group(0).replace('\n', ' ') for m in re.finditer(r'.{0,25}(\*\*|##|//(?!\w+\.)|\{\{\{|\}\}\}|\[\[|\]\]|~|@\[|`|\\\\|%%|<<|>>).{0,25}', prose)]
    left = [l for l in left if '://' not in l]
    return name, len(a), diffs, lost, left

def code_lines(md):
    out, end, ind = [], None, 0
    for l in md.split('\n'):
        m = re.match(r'^(\s*)(`{3,})(\w*)$', l)
        if end is None:
            if m: end, ind = m.group(2), len(m.group(1))
        elif l.strip() == end: end = None
        else: out.append(l[ind:] if not l[:ind].strip() else l)
    return out

def links():
    bad, count, ids = [], 0, {}
    files = [os.path.join(d, f) for d, _, fs in os.walk(tm.OUT) for f in fs if f.endswith('.md')]
    with ThreadPoolExecutor(8) as ex: pages = dict(zip(files, ex.map(lambda f: render(f, 'html'), files)))
    for f in files:
        text, seen, got = pages[f], {}, set(re.findall(r'<a id="([^"]+)"', pages[f]))
        for h in re.findall(r'(?s)<h[1-6][^>]*>(.*?)</h[1-6]>', text):
            s = tm.slug_of(html.unescape(re.sub(r'<[^>]+>', '', h)).replace('\n', ' '))
            k = seen.get(s, 0); seen[s] = k + 1
            got.add(s if not k else '%s-%d' % (s, k))
        ids[os.path.normpath(f)] = got
    for f in files:
        for to in re.findall(r'<a href="([^"]*)"', pages[f]):
            to = html.unescape(to)
            if re.match(r'^[a-z]+:', to): continue
            count += 1
            if not to: bad.append((f, 'a link to nothing')); continue
            path, _, a = to.partition('#')
            full = os.path.normpath(os.path.join(os.path.dirname(f), path)) if path else os.path.normpath(f)
            if not os.path.exists(full): bad.append((f, to, 'no file'))
            elif a and a not in ids.get(full, {a} if not full.endswith('.md') else ()): bad.append((f, to, 'no such place'))
        md = open(f, encoding='utf-8').read()
        for label in re.findall(r'(?m)^\[([^\]]+)\]: ', md):
            if md.lower().count('[%s]' % label.lower()) < 2: bad.append((f, label, 'never used'))
    return count, bad

if __name__ == '__main__':
    many = 200 if '-v' in sys.argv else 6
    with ThreadPoolExecutor(8) as ex: results = list(ex.map(lambda p: compare(*p), tm.PAGES))
    total = 0
    for name, n, diffs, lost, left in results:
        total += n
        if diffs or lost or left:
            print('== %s: %d words, %d differences, %d lost lines of code, %d leftovers' % (name, n, len(diffs), len(lost), len(left)))
            for title, items in (('diff', diffs), ('code', lost), ('left', left)):
                for x in items[:many]: print('  ', title, x)
    count, bad = links()
    print(total, 'words;', count, 'links inside the manual,', len(bad), 'bad')
    for b in bad[:60]: print('  ', *b)

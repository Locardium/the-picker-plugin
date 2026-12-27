"""Bundle the picker sources into the single Lua file that grandMA2 loads.

    python src/build.py
    python src/build.py --preview src/web/_session.json

--preview also writes dev/preview.html (outside dist/, which only holds the plugin files): the
configurator with the given session JSON, so it can be opened in a browser without grandMA2.
Its URL hash picks a screen, for example preview.html#step=colors&mode=edit&group=2&color=red.

The version lives only in src/version.txt and the repository URL only in src/repository.txt;
build.py injects both into the page and the Lua.

Discovery is automatic: dropping a file into shared/, modules/, web/ui/ or web/steps/ includes it.
  shared/*.lua   plain code placed before the panel table; initialization order is the
                 `-- order: N` header on the first line of each file.
  modules/*.lua  panel modules; each returns {order=N, install=function(panel) ... end}.
                 The module name is the file name. Files named *.test.lua or starting
                 with "_" are skipped.
  web/ui/*.js    browser modules, concatenated alphabetically before web/configurator.js.
  web/steps/*.js wizard steps; the first line is `// order: N` and the file must register a step
                 with the same order and a name equal to the file name. Concatenated by order
                 after web/ui/ and before web/configurator.js.
"""
import json
import re
import shutil
import sys
from pathlib import Path

source = Path(__file__).resolve().parent
dist = source.parent / 'dist'
dev = source.parent / 'dev'
moduleName = re.compile(r'^[a-z][A-Za-z0-9]*$')
longBracket = ']====]'


def fail(message):
    sys.exit('build error: ' + message)


def read(path):
    return path.read_text(encoding='utf-8').replace('\r\n', '\n')


def readVersion():
    version = read(source / 'version.txt').strip()
    if not re.fullmatch(r'\d+\.\d+\.\d+', version):
        fail('src/version.txt must contain a version like 1.0.0')
    return version


def readRepository():
    url = read(source / 'repository.txt').strip()
    if not re.fullmatch(r'https://github\.com/[\w.-]+/[\w.-]+', url):
        fail('src/repository.txt must contain a GitHub repository URL')
    return url


def listSources(folder, pattern):
    files = []
    for path in sorted((source / folder).glob(pattern)):
        if path.name.startswith('_') or '.test.' in path.name:
            continue
        files.append(path)
    return files


def discoverShared():
    entries, seen = [], {}
    for path in listSources('shared', '*.lua'):
        text = read(path)
        header = re.match(r'-- order: (\d+)\n', text)
        if not header:
            fail(f'{path.name} needs a first line "-- order: N"')
        order = int(header.group(1))
        if order in seen:
            fail(f'{path.name} and {seen[order]} share order {order}')
        seen[order] = path.name
        entries.append((order, text[header.end():]))
    return ''.join(text + '\n' for _, text in sorted(entries))


def discoverModules():
    entries, orders = [], {}
    for path in listSources('modules', '*.lua'):
        name = path.stem
        if not moduleName.match(name):
            fail(f'module file "{path.name}" must be camelCase starting with a lowercase letter')
        text = read(path)
        match = re.search(r'^return \{order=(\d+)\s*,\s*install=function\(panel\)', text, re.M)
        if not match:
            fail(f'{path.name} must contain "return {{order=N, install=function(panel)"')
        order = int(match.group(1))
        if order in orders:
            fail(f'{path.name} and {orders[order]} share order {order}')
        orders[order] = path.name
        entries.append((name, text))
    return entries


def discoverSteps():
    entries, seen = [], {}
    for path in listSources('web/steps', '*.js'):
        if not moduleName.match(path.stem):
            fail(f'step file "{path.name}" must be camelCase starting with a lowercase letter')
        text = read(path)
        header = re.match(r'// order: (\d+)\n', text)
        if not header:
            fail(f'web/steps/{path.name} needs a first line "// order: N"')
        order = int(header.group(1))
        if order in seen:
            fail(f'web/steps/{path.name} and {seen[order]} share order {order}')
        seen[order] = path.name
        registered = re.search(r"registerStep\(\{\s*name: '(\w+)',\s*order: (\d+),", text)
        if not registered:
            fail(f"web/steps/{path.name} must call registerStep({{name: '...', order: N, ...}})")
        if registered.group(1) != path.stem or int(registered.group(2)) != order:
            fail(f'web/steps/{path.name} registers "{registered.group(1)}" with order {registered.group(2)}; '
                 f'expected "{path.stem}" with order {order}')
        entries.append((order, text[header.end():].rstrip('\n')))
    if not entries:
        fail('web/steps/ has no step files')
    return [text for _, text in sorted(entries)]


def imagesLiteral():
    text = read(source / 'shared' / 'images.lua')
    pairs = re.findall(r'\["([\w-]+)"\] = \{"([^"]+)", "([^"]+)"\}', text)
    if not pairs:
        fail('shared/images.lua has no image entries')
    return 'const images = [' + ', '.join(f'"{empty}"' for _, empty, _ in pairs) + '];'


def buildHtml():
    ui = [read(path).rstrip('\n') for path in sorted(listSources('web/ui', '*.js'), key=lambda p: p.name.lower())]
    script = read(source / 'web' / 'configurator.js').replace('@build:images', imagesLiteral())
    js = '\n\n'.join(ui + discoverSteps()) + '\n' + script
    html = read(source / 'web' / 'configurator.html')
    for token in ('@build:css', '@build:js'):
        if html.count(token) != 1:
            fail(f'web/configurator.html must contain {token} exactly once')
    if '@build:version' not in html:
        fail('web/configurator.html must contain @build:version')
    html = html.replace('@build:version', readVersion()).replace('@build:repo', readRepository())
    html = html.replace('@build:css', read(source / 'web' / 'configurator.css').rstrip('\n'))
    html = html.replace('@build:js', js.rstrip('\n') + '\n')
    if longBracket in html:
        fail('the HTML contains "' + longBracket + '", which would end the Lua long string')
    return html


# Preview only: lets a URL such as preview.html#step=colors&mode=edit open a given step, so every
# screen can be captured from the command line. Never added to the plugin build.
previewRouter = """
(() => {
    const params = new URLSearchParams(location.hash.slice(1));
    if (!params.size) return;
    const modes = ['create', 'edit', 'repair', 'delete'];
    if (params.has('mode')) document.querySelectorAll('.mode-card')[modes.indexOf(params.get('mode'))]?.click();
    if (params.has('group')) state.editGroup = Number(params.get('group'));
    if (params.has('color')) state.selectedColor = params.get('color');
    if (params.has('sessionEnded')) sessionWatch.end();
    steps.forEach(step => state.visited.add(step.name));
    goTo(params.get('step') || 'destination');
})();
"""


def buildPreview(fixture):
    path = Path(fixture).resolve()
    if not path.is_file():
        fail(f'preview fixture {fixture} does not exist')
    try:
        data = json.dumps(json.loads(read(path)), separators=(',', ':'), ensure_ascii=False)
    except ValueError as error:
        fail(f'preview fixture {fixture} is not valid JSON: {error}')
    # Same escaping modules/session.lua applies so a label cannot close the script element.
    data = data.replace('<', '\\u003c').replace('>', '\\u003e').replace('&', '\\u0026')
    html = buildHtml()
    if html.count('__SESSION_DATA__') != 1:
        fail('web/configurator.html must contain __SESSION_DATA__ exactly once')
    dev.mkdir(exist_ok=True)
    output = dev / 'preview.html'
    page = html.replace('__SESSION_DATA__', data)
    end = page.rindex('</script>')
    output.write_text(page[:end] + previewRouter + page[end:], encoding='utf-8', newline='\n')
    print(f'built {output} ({output.stat().st_size} bytes)')


def checkCompatibility():
    installed = tuple(map(int, readVersion().split('.')))
    for since in re.findall(r"since='([^']*)'", read(source / 'shared' / 'compatibility.lua')):
        if not re.fullmatch(r'\d+\.\d+\.\d+', since):
            fail(f'shared/compatibility.lua has an invalid version "{since}"')
        if tuple(map(int, since.split('.'))) > installed:
            fail(f'shared/compatibility.lua needs v{since}, newer than src/version.txt: new pickers would be refused')


def buildLua():
    checkCompatibility()
    html = buildHtml()
    modules = []
    for name, text in discoverModules():
        if name == 'session':
            if text.count('@build:html') != 1:
                fail('modules/session.lua must contain @build:html exactly once')
            text = text.replace('@build:html', html)
        modules.append(f'registerModule("{name}", function()\n{text}end)\n')
    template = read(source / 'picker.lua')
    for token in ('@build:version', '@build:repo'):
        if token not in template:
            fail(f'picker.lua must contain {token}')
    template = template.replace('@build:version', readVersion()).replace('@build:repo', readRepository())
    for token in ('-- @build:shared\n', '-- @build:modules\n'):
        if template.count(token) != 1:
            fail(f'picker.lua must contain "{token.strip()}" exactly once')
    template = template.replace('-- @build:shared\n', discoverShared())
    return template.replace('-- @build:modules\n', ''.join(modules))


def main():
    arguments = sys.argv[1:]
    fixture = None
    if arguments[:1] == ['--preview'] and len(arguments) == 2:
        fixture = arguments[1]
    elif arguments:
        fail('usage: build.py [--preview <session.json>]')
    dist.mkdir(exist_ok=True)
    output = dist / 'the-picker-plugin.lua'
    output.write_text(buildLua(), encoding='utf-8', newline='\n')
    manifest = source.parent / 'the-picker-plugin.xml'
    shutil.copyfile(manifest, dist / manifest.name)
    print(f'built {output} ({output.stat().st_size} bytes)')
    if fixture:
        buildPreview(fixture)


if __name__ == '__main__':
    main()

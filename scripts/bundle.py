import pathlib
import plistlib
import sys
import struct

project = pathlib.Path(sys.argv[1]).resolve()
app = project / 'dist' / '拾光 2.1.app'
iconset = project / '.build' / 'AppIcon.iconset'
chunks = []
for name, kind in [('icon_16x16.png', b'icp4'), ('icon_32x32.png', b'icp5'), ('icon_32x32@2x.png', b'icp6'), ('icon_128x128.png', b'ic07'), ('icon_256x256.png', b'ic08'), ('icon_512x512.png', b'ic09'), ('icon_512x512@2x.png', b'ic10')]:
    content = (iconset / name).read_bytes()
    chunks.append(kind + struct.pack('>I', len(content) + 8) + content)
body = b''.join(chunks)
(app / 'Contents' / 'Resources' / 'AppIcon.icns').write_bytes(b'icns' + struct.pack('>I', len(body) + 8) + body)
info = {
    'CFBundleName': '拾光',
    'CFBundleDisplayName': '拾光 · 创作者 Agent',
    'CFBundleExecutable': 'ShiGuang',
    'CFBundleIdentifier': 'local.shiguang.creator.v211',
    'CFBundlePackageType': 'APPL',
    'CFBundleShortVersionString': '2.1.1',
    'CFBundleVersion': '22',
    'CFBundleIconFile': 'AppIcon',
    'LSMinimumSystemVersion': '14.0',
    'NSHighResolutionCapable': True,
    'NSPrincipalClass': 'NSApplication',
    'WorkspaceDataPath': str(project / 'data'),
}
with (app / 'Contents' / 'Info.plist').open('wb') as output:
    plistlib.dump(info, output)

"""Write LauncherVersion.cs (title, company and version of AC8 Integrated.exe) from the repository's version.json."""
from pathlib import Path
import json, sys
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'scripts'))
from release_version import numeric_version
version=json.loads((Path(__file__).resolve().parents[2]/'version.json').read_text(encoding='utf-8'))['version']
number=numeric_version(version)
assembly=number if number.count('.')==3 else number+'.0'
Path(sys.argv[1]).write_text('\n'.join([
 'using System.Reflection;',
 '[assembly: AssemblyTitle("AC8 Integrated")]',
 '[assembly: AssemblyDescription("AC8 Integrated Community Maintained Edition")]',
 '[assembly: AssemblyCompany("Tenryu0 / Community Maintained Edition")]',
 '[assembly: AssemblyProduct("AC8 Integrated")]',
 f'[assembly: AssemblyVersion("{assembly}")]',
 f'[assembly: AssemblyFileVersion("{number}")]',
 f'[assembly: AssemblyInformationalVersion("{version}")]',''
]),encoding='utf-8')

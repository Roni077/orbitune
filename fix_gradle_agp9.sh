#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

resolve_root() {
  local dir
  for dir in "$PWD" "$SCRIPT_DIR" "$(cd "$SCRIPT_DIR/.." && pwd)"; do
    if [ -f "$dir/android/settings.gradle.kts" ] || [ -f "$dir/android/settings.gradle" ]; then
      echo "$dir"
      return 0
    fi
  done
  return 1
}

ROOT_DIR="$(resolve_root || true)"
if [ -z "$ROOT_DIR" ]; then
  echo "ERROR: Could not locate Flutter project root (expected android/settings.gradle[.kts] in PWD, script dir, or parent)." >&2
  exit 1
fi
echo "Project root: $ROOT_DIR"

python3 - "$ROOT_DIR" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])

def write_if_changed(path: pathlib.Path, new_text: str) -> None:
    old_text = path.read_text(encoding="utf-8")
    if new_text != old_text:
        path.write_text(new_text, encoding="utf-8")
        print(f"Updated: {path.relative_to(root)}")
    else:
        print(f"OK (unchanged): {path.relative_to(root)}")

# 1. android/settings.gradle.kts
settings_path = root / "android/settings.gradle.kts"
settings = settings_path.read_text(encoding="utf-8")
settings = re.sub(
    r'id\("com\.android\.application"\)\s+version\s+"[^"]+"',
    'id("com.android.application") version "9.0.1"',
    settings,
)
settings = re.sub(
    r'id\("org\.jetbrains\.kotlin\.android"\)\s+version\s+"[^"]+"',
    'id("org.jetbrains.kotlin.android") version "2.3.20"',
    settings,
)
write_if_changed(settings_path, settings)

# 2. android/build.gradle.kts
root_gradle_path = root / "android/build.gradle.kts"
root_gradle = root_gradle_path.read_text(encoding="utf-8")
root_gradle = re.sub(
    r'extra\.set\("kotlin_version",\s*"[^"]+"\)',
    'extra.set("kotlin_version", "2.3.20")',
    root_gradle,
)
root_gradle = re.sub(
    r'classpath\("com\.android\.tools\.build:gradle:[^"]+"\)',
    'classpath("com.android.tools.build:gradle:9.0.1")',
    root_gradle,
)
root_gradle = re.sub(
    r'classpath\("org\.jetbrains\.kotlin:kotlin-gradle-plugin:[^"]+"\)',
    'classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.3.20")',
    root_gradle,
)
write_if_changed(root_gradle_path, root_gradle)

# 3. android/app/build.gradle.kts
app_gradle_path = root / "android/app/build.gradle.kts"
app_gradle = app_gradle_path.read_text(encoding="utf-8")
app_gradle = re.sub(r'^\s*id\("kotlin-android"\)\r?\n', "", app_gradle, flags=re.MULTILINE)
app_gradle = re.sub(r'\bcompileSdk\s*=\s*\d+', "compileSdk = 36", app_gradle)
app_gradle = re.sub(
    r'\bminSdk\s*=\s*(?:1\d|2[0-3])\b',
    "minSdk = flutter.minSdkVersion",
    app_gradle,
)
app_gradle = re.sub(
    r'\n*dependencies\s*\{\s*implementation\("org\.jetbrains\.kotlin:kotlin-stdlib-jdk8:[^"]+"\)\s*\}\s*$',
    "",
    app_gradle,
    flags=re.MULTILINE,
)
if "compilerOptions" not in app_gradle:
    app_gradle = app_gradle.rstrip() + (
        "\n\nkotlin {\n"
        "    compilerOptions {\n"
        "        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17\n"
        "    }\n"
        "}"
    )
write_if_changed(app_gradle_path, app_gradle)

# 4. android/gradle.properties
props_path = root / "android/gradle.properties"
lines = props_path.read_text(encoding="utf-8").splitlines()
drop_prefixes = (
    "android.enableJetifier=",
    "android.defaults.buildfeatures.buildconfig=",
    "# This builtInKotlin flag was added automatically",
)
desired = {
    "org.gradle.daemon": "org.gradle.daemon=false",
    "org.gradle.parallel": "org.gradle.parallel=false",
    "org.gradle.workers.max": "org.gradle.workers.max=4",
    "android.builtInKotlin": "android.builtInKotlin=true",
    "android.newDsl": "android.newDsl=false",
    "android.enableResourceOptimizations": "android.enableResourceOptimizations=false",
}
seen = set()
out_lines = []
for line in lines:
    if any(line.startswith(p) for p in drop_prefixes):
        continue
    replaced = False
    for key, val in desired.items():
        if re.match(rf"^\s*{re.escape(key)}\s*=", line):
            out_lines.append(val)
            seen.add(key)
            replaced = True
            break
    if not replaced:
        out_lines.append(line)

if "org.gradle.workers.max" not in seen:
    try:
        idx = out_lines.index("org.gradle.parallel=false") + 1
    except ValueError:
        idx = len(out_lines)
    out_lines.insert(idx, desired["org.gradle.workers.max"])
    seen.add("org.gradle.workers.max")

for key in (
    "org.gradle.daemon",
    "org.gradle.parallel",
    "android.builtInKotlin",
    "android.newDsl",
    "android.enableResourceOptimizations",
):
    if key not in seen:
        out_lines.append(desired[key])

write_if_changed(props_path, "\n".join(out_lines))

# 5. android/gradle/wrapper/gradle-wrapper.properties
wrapper_path = root / "android/gradle/wrapper/gradle-wrapper.properties"
if wrapper_path.is_file():
    wrapper = wrapper_path.read_text(encoding="utf-8")
    wrapper = re.sub(
        r'^distributionUrl=.*$',
        r'distributionUrl=https\\://services.gradle.org/distributions/gradle-9.1.0-bin.zip',
        wrapper,
        flags=re.MULTILINE,
    )
    if re.search(r'^networkTimeout=', wrapper, flags=re.MULTILINE):
        wrapper = re.sub(
            r'^networkTimeout=\d+$',
            'networkTimeout=120000',
            wrapper,
            flags=re.MULTILINE,
        )
    else:
        wrapper = wrapper.rstrip() + "\nnetworkTimeout=120000"
    write_if_changed(wrapper_path, wrapper)
PY

if [ -f "$ROOT_DIR/android/gradlew" ]; then
  (cd "$ROOT_DIR/android" && sh gradlew --stop >/dev/null 2>&1 || true)
fi

rm -rf "$ROOT_DIR/build/app/intermediates/optimized_processed_res/release"
echo "Gradle AGP 9 & A21s configuration verified."

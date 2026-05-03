#!/usr/bin/env python3
"""Build offline version of sign_language_app.html with embedded SDK."""

import sys, os

log_path = os.path.join(os.path.dirname(__file__), 'build_log.txt')
log_f = open(log_path, 'w', encoding='utf-8')

def log(msg):
    log_f.write(msg + '\n')
    log_f.flush()

HTML_PATH = os.path.join(os.path.dirname(__file__), 'sign_language_app.html')
SDK_PATH = os.path.join(os.path.dirname(__file__), 'assets', 'vision_inline.js')
OUTPUT_PATH = os.path.join(os.path.dirname(__file__), 'sign_language_offline.html')

try:
    with open(HTML_PATH, 'r', encoding='utf-8') as f:
        html = f.read()
    log(f'HTML: {len(html)} bytes')

    with open(SDK_PATH, 'r', encoding='utf-8') as f:
        sdk_js = f.read()
    log(f'SDK:  {len(sdk_js)} bytes')

    # 1. Extract everything before <script type="module">
    script_start = html.find('<script type="module">')
    if script_start < 0:
        log('ERROR: Cannot find <script type="module">')
        sys.exit(1)
    log(f'script_start: {script_start}')
    before_script = html[:script_start]

    # 2. Extract the full app JS (everything from after import to </script>)
    script_end = html.find('</script>', script_start)
    if script_end < 0:
        log('ERROR: Cannot find </script>')
        sys.exit(1)
    log(f'script_end: {script_end}')
    # Get everything between <script type="module"> and </script>
    app_js = html[script_start + len('<script type="module">'):script_end].strip()
    log(f'app_js: {len(app_js)} bytes')

    # 3. Extract everything after the </script>
    after_script = html[script_end + len('</script>'):]

    # 4. Replace MODEL_URL to local
    app_js = app_js.replace(
        "const MODEL_URL = 'https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task';",
        "const MODEL_URL = './assets/gesture_recognizer.task';"
    )

    # 5. Build new script section (SDK + app JS)
    new_script = f"""<!-- MediaPipe Tasks Vision v0.10.18 (OFFLINE - SDK Embedded) -->
<!-- All WASM/model files loaded from ./assets/ -->
<script>
// ========== Embedded MediaPipe SDK ==========
// Source: @mediapipe/tasks-vision@0.10.18 (jsDelivr +esm bundle)
{sdk_js}
</script>

<script>
{app_js}
</script>
"""

    # 6. Assemble final HTML
    final_html = before_script + new_script + after_script

    # 7. Update version strings
    final_html = final_html.replace(
        '支持 MediaPipe AI 实时手部追踪 &middot; v3.2',
        '支持 MediaPipe AI 实时手部追踪 &middot; v4.0 (离线版)'
    )
    final_html = final_html.replace('3.2.0', '4.0.0')

    with open(OUTPUT_PATH, 'w', encoding='utf-8') as f:
        f.write(final_html)

    log(f'Output: {len(final_html)} bytes')
    log(f'Written to: {OUTPUT_PATH}')
    log('Done!')

except Exception as e:
    log(f'ERROR: {e}')
    import traceback
    log(traceback.format_exc())
    sys.exit(1)
finally:
    log_f.close()

# YouTube Transcript Converter

A small local web app: paste a YouTube URL, get a timestamped Markdown
transcript and an extractive summary. All processing runs locally on your
machine.

## Stack

- **FastAPI** + **uvicorn** -- backend
- **youtube-transcript-api** -- pulls captions from YouTube
- **Tailwind CSS (CDN)** -- styling, no build step
- Vanilla JS, single HTML page -- no frontend framework

## First-time setup (Windows)

1. Install Python 3.10+ from https://www.python.org/downloads/  
   During install, tick **"Add Python to PATH"**.
2. Double-click **`setup.bat`** in this folder. The window stays open and
   shows progress at each step (1/4 to 4/4). If anything fails it pauses
   and tells you exactly what went wrong.

## Running the app

Double-click **`run.bat`**. It will:

1. Activate `.venv`
2. Start `uvicorn` on `http://127.0.0.1:8000`
3. Open your browser tab automatically

Press **Ctrl+C** in the terminal to stop the server. The window pauses
after the server exits so you can read any error message.

To use a different port: `run.bat 8765`

## Helper scripts

| File          | What it does |
|---------------|--------------|
| `setup.bat`   | Creates `.venv` and installs dependencies. Pauses on every error so you can read the message. |
| `run.bat`     | Starts the server. Pauses at the end whether it exits cleanly or crashes. |
| `status.bat`  | Lists Python processes, uvicorn-running PIDs, and which PID (if any) is listening on port 8000. |
| `stop.bat`    | Force-kills any uvicorn server and any process holding port 8000. |

### "How do I check if something is still running?"

Double-click **`status.bat`**. You'll see, at minimum:

- All `python.exe` processes
- The PID of any python running uvicorn
- The PID of whatever (if anything) is listening on port 8000

If it shows a process you want to stop, double-click **`stop.bat`**, or
manually run `taskkill /F /PID <pid>` in a terminal.

You can also use these PowerShell commands manually:

```powershell
# List python processes
Get-Process python -ErrorAction SilentlyContinue

# Check what's on port 8000
Get-NetTCPConnection -LocalPort 8000 -ErrorAction SilentlyContinue

# Kill a specific PID
Stop-Process -Id <pid> -Force
```

## macOS / Linux

```bash
chmod +x setup.sh run.sh
./setup.sh
./run.sh
```

## API

The frontend just calls one endpoint:

```http
POST /api/convert
Content-Type: application/json

{ "url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ" }
```

Response:

```json
{
  "title": "...",
  "author": "...",
  "video_id": "dQw4w9WgXcQ",
  "duration_sec": 213.4,
  "word_count": 412,
  "entry_count": 87,
  "transcript_md": "# ...\n## Transcript\n**[00:01]** ...",
  "summary_md":    "# Summary: ...\n## Key Points\n- ..."
}
```

Health check: `GET /api/health` -> `{"ok": true}`.

## Notes

- The summary is **extractive** -- it ranks sentences by frequency-weighted
  scoring (TF-style with stopword filtering) and picks the top ones in
  chronological order. No LLM call is made, so you don't need an API key.
- Videos without captions return a 404 with a clear message.

## Troubleshooting

**`setup.bat` says it can't remove `.venv`.**  
Close any IDE / terminal that has it open, then re-run. As a last resort,
delete the `.venv` folder manually and run setup again.

**Port 8000 is already in use.**  
Run `status.bat` to see what's holding it, then either `stop.bat` or
`run.bat 8765` to use a different port.

**Browser shows "this site can't be reached".**  
Wait a couple seconds -- uvicorn takes a moment to bind. Refresh.

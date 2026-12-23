GODOT 4 + FASTAPI NETWORK BRIDGE (STARTER)

What this does
--------------
This starter project lets a Godot 4 game send a message to a small Python
server running on the SAME computer. The server sends a reply back.

This is a connection test, not a ChatGPT connection yet. The starter server
echoes the message so you can verify the network bridge works before adding
an AI service.

1) Start the Python server
--------------------------
Open the "server" folder in Visual Studio Code or Visual Studio.

Open a terminal in that folder and run:

    py -m venv .venv

Windows PowerShell:
    .\.venv\Scripts\Activate.ps1

Then install and run:

    pip install -r requirements.txt
    uvicorn main:app --reload --host 127.0.0.1 --port 8000

Keep this terminal open. The server should say it is running on
http://127.0.0.1:8000

You can check it in a browser at:
    http://127.0.0.1:8000/health

2) Open the Godot project
-------------------------
In Godot 4, choose Import, then select the "godot_client/project.godot"
file. Open the project and press F6 or F5.

Click "Check connection". It should show the server is online.
Type a message and click "Send message". The server should reply.

Troubleshooting
---------------
- If "py" is not recognized, install Python 3 from python.org and enable
  the option to add Python to PATH.
- If PowerShell blocks activation, use Command Prompt instead:
      .venv\\Scripts\\activate.bat
- Keep the server and Godot running on the same computer for this first test.
- If port 8000 is already in use, stop the other server or choose another
  port and update SERVER_URL in Main.gd.

Next step
---------
After this basic connection works, the server can be extended to call an AI
service using a privately stored API key. Do not put API keys in a Godot
project or share them in chat.

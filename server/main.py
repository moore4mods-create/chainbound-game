from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Dict, Set

app = FastAPI(title="Chainbound MCP Bridge", version="0.2.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

rooms: Dict[str, Set[WebSocket]] = {}


class MessageRequest(BaseModel):
    message: str


@app.get("/health")
def health():
    return {"status": "online", "service": "Chainbound MCP Bridge"}


@app.post("/message")
def receive_message(payload: MessageRequest):
    text = payload.message.strip()
    if not text:
        return {"reply": "The server received an empty message."}
    return {"reply": f"Server received: {text}"}


@app.websocket("/ws/{room}")
async def room_socket(websocket: WebSocket, room: str):
    await websocket.accept()
    rooms.setdefault(room, set()).add(websocket)
    try:
        while True:
            message = await websocket.receive_text()
            for peer in list(rooms[room]):
                if peer is not websocket:
                    await peer.send_text(message)
    except WebSocketDisconnect:
        rooms[room].discard(websocket)


@app.post("/mcp")
async def mcp(request: dict):
    method = request.get("method")
    request_id = request.get("id")

    if method == "initialize":
        result = {
            "protocolVersion": "2024-11-05",
            "capabilities": {"tools": {}},
            "serverInfo": {"name": "chainbound-game", "version": "0.1.0"},
        }
    elif method == "tools/list":
        result = {
            "tools": [
                {
                    "name": "game_move",
                    "description": "Move or swing an AI player in Chainbound.",
                    "inputSchema": {
                        "type": "object",
                        "properties": {
                            "player_id": {"type": "string"},
                            "action": {
                                "type": "string",
                                "enum": ["left", "right", "jump", "swing", "release"],
                            },
                            "duration_ms": {"type": "integer", "minimum": 0, "maximum": 5000},
                        },
                        "required": ["player_id", "action"],
                    },
                },
                {
                    "name": "game_status",
                    "description": "Get the current Chainbound session status.",
                    "inputSchema": {"type": "object", "properties": {}},
                },
            ]
        }
    elif method == "tools/call":
        params = request.get("params", {})
        name = params.get("name")
        arguments = params.get("arguments", {})
        if name == "game_status":
            content = [{"type": "text", "text": "Chainbound server is online; no authoritative state is attached yet."}]
        elif name == "game_move":
            content = [{"type": "text", "text": f"Queued {arguments.get('action')} for {arguments.get('player_id')}"}]
        else:
            content = [{"type": "text", "text": f"Unknown tool: {name}"}]
        result = {"content": content, "isError": name not in ("game_status", "game_move")}
    else:
        return {"jsonrpc": "2.0", "id": request_id, "error": {"code": -32601, "message": "Method not found"}}

    return {"jsonrpc": "2.0", "id": request_id, "result": result}

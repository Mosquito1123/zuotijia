#!/usr/bin/env python3
"""Local OpenAI-compatible mock LLM for end-to-end UI tests of 做题家.

This is NOT a real model. It returns deterministic, well-formed Chat Completions
responses for one arithmetic tutor flow so the app's real networking stack
(URLSession -> OpenAICompatibleClient -> JSON parsing -> UI state machine) can be
verified without a paid API key.

Usage:
    python3 scripts/mock_llm_server.py --port 8765 --log .artifacts/mock_llm_requests.jsonl
"""
from __future__ import annotations

import argparse
import json
import re
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOCK = threading.Lock()
REQUEST_LOG: list[dict] = []
LOG_PATH: str | None = None


def log_request(entry: dict) -> None:
    with LOCK:
        REQUEST_LOG.append(entry)
        if LOG_PATH:
            with open(LOG_PATH, "a", encoding="utf-8") as handle:
                handle.write(json.dumps(entry, ensure_ascii=False) + "\n")


def section(text: str, tag: str) -> str:
    match = re.search(rf"<{tag}>\s*(.*?)\s*</{tag}>", text, re.S)
    return match.group(1).strip() if match else ""


def prepare_payload(user_text: str) -> dict:
    question = section(user_text, "question") or user_text
    if "7 + 8" in question or "7+8" in question:
        return {
            "reference_answer": "15",
            "accepted_answers": ["15", "十五"],
            "options": [],
            "answer_kind": "numeric",
            "knowledge_points": ["两位数加法", "进位加法"],
            "hints": [
                "先算个位：7 + 8 等于多少？",
                "个位相加满十，要向十位进 1。",
                "把进位后的结果写下来，再检查一遍。",
            ],
            "steps": [
                {"title": "个位相加", "detail": "7 + 8 = 15，个位写 5，向十位进 1。"},
                {"title": "写出结果", "detail": "十位没有别的数，进位 1 写在十位，结果是 15。"},
            ],
            "follow_ups": ["为什么个位满十要进位？", "能再举一个进位加法的例子吗？"],
            "likely_error_types": ["calculation", "concept"],
            "rubric": [],
            "feedback": "先算个位，再处理进位。",
            "confidence": 0.98,
        }
    # Generic fallback: still a valid numeric question.
    return {
        "reference_answer": "0",
        "accepted_answers": ["0"],
        "options": [],
        "answer_kind": "numeric",
        "knowledge_points": ["综合应用"],
        "hints": ["先读题，找出已知条件。", "想一想用哪个数量关系。", "列出算式后再计算。"],
        "steps": [
            {"title": "读题", "detail": "圈出已知条件和问题。"},
            {"title": "列式", "detail": "根据数量关系列式计算并检查。"},
        ],
        "follow_ups": ["从哪里开始想？"],
        "likely_error_types": ["method"],
        "rubric": [],
        "feedback": "先理清条件再列式。",
        "confidence": 0.7,
    }


def evaluate_payload(user_text: str) -> dict:
    student = section(user_text, "student_answer")
    reference_match = re.search(r"参考答案：\s*([^\n]+)", user_text)
    reference = reference_match.group(1).strip() if reference_match else ""
    if student == reference:
        return {
            "correctness": "correct",
            "error_type": None,
            "error_explanation": "",
            "feedback": "答案正确，步骤也完整。",
            "confidence": 0.99,
            "knowledge_points": ["两位数加法"],
        }
    if "7 + 8" in user_text:
        return {
            "correctness": "incorrect",
            "error_type": "calculation",
            "error_explanation": "个位 7 + 8 = 15，满十要向十位进 1；写成 14 是漏掉了进位。",
            "feedback": "思路是对的，再检查个位相加后的进位。",
            "confidence": 0.97,
            "knowledge_points": ["两位数加法", "进位加法"],
        }
    return {
        "correctness": "incorrect",
        "error_type": "calculation",
        "error_explanation": "计算结果与参考答案不一致。",
        "feedback": "再检查每一步计算。",
        "confidence": 0.8,
        "knowledge_points": ["综合应用"],
    }


def variants_payload(_user_text: str) -> dict:
    return {
        "variants": [
            {
                "stem": "What is 8 + 9? Answer with the number.",
                "options": [],
                "answer": "17",
                "accepted_answers": ["17"],
                "answer_kind": "numeric",
                "knowledge_points": ["两位数加法", "进位加法"],
                "hints": ["先算 8 + 9 的个位。", "个位满十要向十位进 1。", "进位后十位是几？"],
                "steps": [
                    {"title": "个位相加", "detail": "8 + 9 = 17，个位写 7，向十位进 1。"},
                    {"title": "写出结果", "detail": "十位是进位 1，结果是 17。"},
                ],
                "likely_error_types": ["calculation"],
                "estimated_minutes": 2,
            }
        ]
    }


def verify_payload(user_text: str) -> dict:
    answer_match = re.search(r"候选答案：\s*([^\n]+)", user_text)
    candidate = answer_match.group(1).strip() if answer_match else ""
    if "7 + 8" in user_text or "7+8" in user_text:
        return {
            "verdict": "verified",
            "corrected_answer": "",
            "corrected_steps": [],
            "issues": [],
            "clarification_question": "",
            "confidence": 0.98,
            "summary": "已独立验算：个位相加满十进一，答案与步骤一致。",
        }
    return {
        "verdict": "verified",
        "corrected_answer": "",
        "corrected_steps": [],
        "issues": [],
        "clarification_question": "",
        "confidence": 0.9,
        "summary": f"已独立复核候选答案（{candidate or '无'}），未发现矛盾。",
    }


def chat_reply(user_text: str) -> str:
    if "进位" in user_text or "15" in user_text:
        return "因为 7 + 8 = 15：个位 7 加 8 得 15，写 5 向十位进 1，所以结果是 15。你能试着算一算 6 + 7 吗？"
    if "例子" in user_text:
        return "比如 8 + 9：个位 8 + 9 = 17，写 7 向十位进 1，所以等于 17。你愿意自己再算一道吗？"
    return "我们先看第一步：把个位相加，再处理进位。你觉得 7 + 8 的个位应该写几呢？"


def classify(system: str) -> str:
    if "独立复核老师" in system or "二次验算" in system:
        return "verify"
    if "K12 作业教练" in system:
        return "prepare"
    if "作业批改老师" in system:
        return "evaluate"
    if "命题老师" in system:
        return "variants"
    if "连接测试助手" in system:
        return "test"
    if "AI 老师" in system:
        return "chat"
    return "unknown"


def make_content(kind: str, messages: list[dict]) -> str:
    system = "\n".join(m.get("content", "") for m in messages if m.get("role") == "system")
    user_messages = [m.get("content", "") for m in messages if m.get("role") == "user"]
    last_user = user_messages[-1] if user_messages else ""
    if kind == "prepare":
        return json.dumps(prepare_payload(last_user), ensure_ascii=False)
    if kind == "verify":
        return json.dumps(verify_payload(last_user), ensure_ascii=False)
    if kind == "evaluate":
        return json.dumps(evaluate_payload(last_user), ensure_ascii=False)
    if kind == "variants":
        return json.dumps(variants_payload(last_user), ensure_ascii=False)
    if kind == "test":
        return "连接成功"
    if kind == "chat":
        return chat_reply(last_user)
    return "{}"


class Handler(BaseHTTPRequestHandler):
    server_version = "ZuoTiJiaMockLLM/1.0"

    def log_message(self, fmt: str, *args) -> None:  # silence default stderr access log
        return

    def _send(self, status: int, payload: dict) -> None:
        data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self) -> None:
        if self.path.rstrip("/") in ("/health", "/v1/health"):
            self._send(200, {"status": "ok", "service": "zuotijia-mock-llm", "requests": len(REQUEST_LOG)})
            return
        if self.path.rstrip("/") == "/__requests":
            with LOCK:
                self._send(200, {"count": len(REQUEST_LOG), "requests": REQUEST_LOG})
            return
        self._send(404, {"error": {"message": "not found"}})

    def do_POST(self) -> None:
        if not self.path.rstrip("/").endswith("/chat/completions"):
            self._send(404, {"error": {"message": "only /chat/completions is supported"}})
            return
        length = int(self.headers.get("Content-Length", "0") or "0")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            body = json.loads(raw.decode("utf-8"))
        except Exception:
            self._send(400, {"error": {"message": "invalid json"}})
            return
        messages = body.get("messages") or []
        system = "\n".join(m.get("content", "") for m in messages if m.get("role") == "system")
        kind = classify(system)
        content = make_content(kind, messages)
        last_user_preview = next((m.get("content", "")[:160] for m in reversed(messages) if m.get("role") == "user"), "")
        log_request({
            "path": self.path,
            "kind": kind,
            "model": body.get("model"),
            "message_count": len(messages),
            "json_mode": bool(body.get("response_format")),
            "authorization_present": bool(self.headers.get("Authorization")),
            "last_user_preview": last_user_preview,
        })
        self._send(200, {
            "id": "chatcmpl-mock",
            "object": "chat.completion",
            "created": 0,
            "model": body.get("model", "mock-tutor"),
            "choices": [
                {"index": 0, "message": {"role": "assistant", "content": content}, "finish_reason": "stop"}
            ],
            "usage": {"prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0},
        })


def main() -> None:
    global LOG_PATH
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--log", default=None)
    args = parser.parse_args()
    LOG_PATH = args.log
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(f"Mock LLM listening on http://{args.host}:{args.port} (log: {args.log or 'disabled'})", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()

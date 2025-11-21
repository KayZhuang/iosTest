from __future__ import annotations

from pathlib import Path
from typing import Any, Dict

import yaml


def load_yaml_file(path: str) -> Dict[str, Any]:
    """读取 YAML 文件并以字典返回，供 Robot Framework 使用。"""
    file_path = Path(path).expanduser()
    if not file_path.is_absolute():
        file_path = Path.cwd() / file_path

    if not file_path.exists():
        raise FileNotFoundError(f"YAML 文件不存在: {file_path}")

    content = yaml.safe_load(file_path.read_text(encoding="utf-8"))

    if content is None:
        return {}

    if not isinstance(content, dict):
        raise ValueError(f"YAML 文件必须返回字典，实际类型为: {type(content).__name__}")

    return dict(content)


#!/usr/bin/env python3
"""
词库合并脚本
读取 assets/json-full/ 下的原始JSON文件，合并去重后输出到 assets/vocab_merged/
"""
import json
import os
from collections import defaultdict
from pathlib import Path

SCRIPT_DIR = Path(__file__).parent
PROJECT_ROOT = SCRIPT_DIR.parent
INPUT_DIR = PROJECT_ROOT / "assets" / "json-full"
OUTPUT_DIR = PROJECT_ROOT / "assets" / "vocab_merged"

# 词库分组映射: base_name -> (display_name, category)
BOOK_CONFIG = {
    "PEPXiaoXue3": ("小学英语(PEP)三年级", "基础教育"),
    "PEPXiaoXue4": ("小学英语(PEP)四年级", "基础教育"),
    "PEPXiaoXue5": ("小学英语(PEP)五年级", "基础教育"),
    "PEPXiaoXue6": ("小学英语(PEP)六年级", "基础教育"),
    "PEPChuZhong7": ("初中英语(PEP)七年级", "基础教育"),
    "PEPChuZhong8": ("初中英语(PEP)八年级", "基础教育"),
    "PEPChuZhong9": ("初中英语(PEP)九年级", "基础教育"),
    "ChuZhong": ("初中英语(其他)", "基础教育"),
    "WaiYanSheChuZhong": ("初中英语(外研社)", "基础教育"),
    "PEPGaoZhong": ("高中英语(PEP)", "基础教育"),
    "BeiShiGaoZhong": ("高中英语(北师大)", "基础教育"),
    "GaoZhong": ("高中英语(其他)", "基础教育"),
    "CET4": ("CET-4 核心词汇", "考试词汇"),
    "CET6": ("CET-6 核心词汇", "考试词汇"),
    "KaoYan": ("考研英语词汇", "考试词汇"),
    "Level4": ("专业四级词汇", "考试词汇"),
    "Level8": ("专业八级词汇", "考试词汇"),
    "IELTS": ("雅思核心词汇", "出国留学"),
    "TOEFL": ("托福核心词汇", "出国留学"),
    "GRE": ("GRE 核心词汇", "出国留学"),
    "GMAT": ("GMAT 核心词汇", "出国留学"),
    "SAT": ("SAT 核心词汇", "出国留学"),
    "BEC": ("BEC 商务英语", "商务英语"),
}


def get_base_name(filename: str) -> str:
    """从文件名提取基础名称，丢弃luan(乱序)版本"""
    name = filename.replace(".json", "")
    if "luan" in name.lower():
        return None
    # 去掉 _N 后缀
    parts = name.rsplit("_", 1)
    if len(parts) == 2 and parts[1].isdigit():
        return parts[0]
    return name


def content_richness(item: dict) -> int:
    """计算条目的数据丰富度(用于去重时选择更完整的条目)"""
    content = item.get("content", {}).get("word", {}).get("content", {})
    score = 0
    # 释义数量
    trans = content.get("trans", [])
    score += len(json.dumps(trans, ensure_ascii=False))
    # 例句数量
    sentences = content.get("sentence", {}).get("sentences", [])
    score += len(json.dumps(sentences, ensure_ascii=False))
    # 同义词
    syno = content.get("syno", {})
    score += len(json.dumps(syno, ensure_ascii=False)) // 2
    # 短语
    phrase = content.get("phrase", {})
    score += len(json.dumps(phrase, ensure_ascii=False)) // 2
    return score


def dedup_words(items: list) -> list:
    """按headWord去重，保留数据更丰富的条目"""
    word_map = {}
    for item in items:
        head_word = item["headWord"]
        if head_word not in word_map:
            word_map[head_word] = item
        else:
            existing = word_map[head_word]
            if content_richness(item) > content_richness(existing):
                word_map[head_word] = item
            elif content_richness(item) == content_richness(existing):
                # 丰富度相同时，保留wordRank更小的
                if item.get("wordRank", 99999) < existing.get("wordRank", 99999):
                    word_map[head_word] = item
    return list(word_map.values())


def reassign_book_id(items: list, base_name: str) -> list:
    """刷新所有条目的bookId和wordId"""
    # 按字母排序
    items.sort(key=lambda x: x["headWord"].lower())

    for i, item in enumerate(items, 1):
        item["bookId"] = base_name
        item["wordRank"] = i
        # 刷新wordId
        word_content = item.get("content", {}).get("word", {})
        word_content["wordId"] = f"{base_name}_{i}"
        # 同时更新顶层的wordId(如果有)
        if "wordId" in item:
            item["wordId"] = f"{base_name}_{i}"

    return items


def process_book_group(base_name: str, file_paths: list) -> dict:
    """处理一个词库分组"""
    all_items = []
    for fp in file_paths:
        with open(fp, "r", encoding="utf-8") as f:
            data = json.load(f)
            all_items.extend(data)

    print(f"  {base_name}: 合并 {len(all_items)} 个条目", end="")

    # 去重
    deduped = dedup_words(all_items)
    print(f" -> 去重后 {len(deduped)} 个", end="")

    # 刷新bookId和排序
    result = reassign_book_id(deduped, base_name)
    print(f" -> bookId={base_name}")

    return {
        "base_name": base_name,
        "display_name": BOOK_CONFIG.get(base_name, (base_name, "其他"))[0],
        "category": BOOK_CONFIG.get(base_name, (base_name, "其他"))[1],
        "total_words": len(result),
        "words": result,
    }


def main():
    # 创建输出目录
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    # 按基础名称分组文件
    groups = defaultdict(list)
    for filename in sorted(os.listdir(INPUT_DIR)):
        if not filename.endswith(".json"):
            continue
        base_name = get_base_name(filename)
        if base_name is None:
            print(f"跳过乱序版本: {filename}")
            continue
        groups[base_name].append(INPUT_DIR / filename)

    print(f"发现 {len(groups)} 个词库分组\n")

    book_summary = []
    for base_name in sorted(groups.keys()):
        file_paths = groups[base_name]
        result = process_book_group(base_name, file_paths)

        # 输出合并后的JSON
        output_path = OUTPUT_DIR / f"{base_name}.json"
        with open(output_path, "w", encoding="utf-8") as f:
            json.dump(result["words"], f, ensure_ascii=False, indent=None)

        book_summary.append({
            "bookId": base_name,
            "name": result["display_name"],
            "category": result["category"],
            "totalWords": result["total_words"],
        })

    # 输出词库索引(可选，方便调试)
    summary_path = OUTPUT_DIR / "_books_index.json"
    with open(summary_path, "w", encoding="utf-8") as f:
        json.dump(book_summary, f, ensure_ascii=False, indent=2)

    print(f"\n完成! 共生成 {len(book_summary)} 个词库文件到 {OUTPUT_DIR}")
    print(f"词库索引: {summary_path}")


if __name__ == "__main__":
    main()

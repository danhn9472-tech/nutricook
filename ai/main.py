from fastapi import FastAPI, UploadFile, File
from transformers import pipeline
from PIL import Image
import io
import torch

app = FastAPI()

VNFOOD_LABELS = [
    "Bánh bèo",
    "Bánh bột lọc",
    "Bánh căn",
    "Bánh canh",
    "Bánh chưng",
    "Bánh cuốn",
    "Bánh đúc",
    "Bánh giò",
    "Bánh khọt",
    "Bánh mì",
    "Bánh pía",
    "Bánh tét",
    "Bánh tráng nướng",
    "Bánh xèo",
    "Bún bò Huế",
    "Bún đậu mắm tôm",
    "Bún mắm",
    "Bún riêu",
    "Bún thịt nướng",
    "Cá kho tộ",
    "Canh chua",
    "Cao lầu",
    "Cháo lòng",
    "Cơm tấm",
    "Gỏi cuốn",
    "Hủ tiếu",
    "Mì Quảng",
    "Nem chua",
    "Phở",
    "Xôi xéo",
]

device = 0 if torch.cuda.is_available() else -1
pipe = pipeline(
    "image-classification",
    model="vuongnhathien/SwinV2-30VNFood",
    device=device
)

def resolve_label(raw_label) -> str:
    if isinstance(raw_label, int) or (isinstance(raw_label, str) and raw_label.isdigit()):
        idx = int(raw_label)
        if 0 <= idx < len(VNFOOD_LABELS):
            return VNFOOD_LABELS[idx]
    return str(raw_label)

@app.post("/predict-tag")
async def predict_tag(file: UploadFile = File(...), threshold: float = 0.5):
    contents = await file.read()
    image = Image.open(io.BytesIO(contents)).convert("RGB")

    # Chỉ lấy duy nhất 1 kết quả cao nhất
    result = pipe(image, top_k=1)[0]
    score = result["score"]

    if score < threshold:
        return {"is_food": False, "tag": None, "confidence": round(score, 3)}

    label = resolve_label(result["label"])
    return {
        "is_food": True,
        "tag": f"#{label.replace(' ', '_').lower()}",
        "label": label,
        "confidence": round(score, 3)
    }
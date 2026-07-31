from fastapi import FastAPI, UploadFile, File
from PIL import Image
import tensorflow as tf
import numpy as np
import io

app = FastAPI()

classes = [
    "algae",
    "major_crack",
    "minor_crack",
    "normal",
    "peeling",
    "spalling",
    "stain",
]

classes_fr = {
    "algae": "Présence d'humidité",
    "major_crack": "Fissure importante",
    "minor_crack": "Fissure légère",
    "normal": "Aucun défaut",
    "peeling": "Dégradation de surface",
    "spalling": "Détérioration du béton",
    "stain": "Trace ou tache",
}

interpreter = tf.lite.Interpreter(
    model_path="building_defect_model.tflite"
)
interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()


@app.get("/")
def root():
    return {
        "message": "PI Project AI Service Running"
    }


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    image_bytes = await file.read()

    img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    img_resized = img.resize((224, 224))

    # IMPORTANT: pas de /255, comme dans Colab
    img_array = np.array(img_resized, dtype=np.float32)

    img_array = np.expand_dims(img_array, axis=0)

    interpreter.set_tensor(
        input_details[0]["index"],
        img_array,
    )

    interpreter.invoke()

    prediction = interpreter.get_tensor(
        output_details[0]["index"]
    )[0]

    classe_index = int(np.argmax(prediction))
    classe_en = classes[classe_index]
    classe_fr = classes_fr[classe_en]
    confiance = float(prediction[classe_index]) * 100

    return {
        "label": classe_fr,
        "rawLabel": classe_en,
        "confidence": round(confiance, 2),
        "scores": {
            classes_fr[classes[i]]: round(float(score) * 100, 2)
            for i, score in enumerate(prediction)
        },
    }
import json
import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel
import ollama
import chromadb
from sentence_transformers import SentenceTransformer
from typing import Optional, List

# --- SETUP ---
DB_PATH = "./botany_db"
client = chromadb.PersistentClient(path=DB_PATH)
collection = client.get_or_create_collection(name="survival_guide")
encoder = SentenceTransformer('all-MiniLM-L6-v2')

app = FastAPI(title="Pocket Medic AI API")

class SymptomPayload(BaseModel):
    text_prompt: str
    images_b64: Optional[List[str]] = None

def find_relevant_info(text_prompt: str):
    try:
        query_vector = encoder.encode(text_prompt).tolist()
        results = collection.query(query_embeddings=[query_vector], n_results=3)
        if results.get('documents') and results['documents'][0]:
            return "\n\n".join(results['documents'][0])
        return "No specific botanical or survival data found in the guide."
    except Exception as e:
        return f"Database error: {str(e)}"

def analyze_symptom(text_prompt: str, images_b64: List[str] = None) -> dict:
    context = find_relevant_info(text_prompt)
    
    # Strictly enforced system prompt
    strict_prompt = (
        "You are a Survival Medic AI. You must respond ONLY with a raw JSON object. "
        "Do not include any introductory or concluding text. "
        "If analyzing images, look for poisonous traits or injury severity. "
        "The output must follow this format exactly: "
        "{'severity': '...', 'likely_issue': '...', 'immediate_steps': [...], 'seek_help': bool, 'disclaimer': '...'}"
    )

    messages = [
        {"role": "system", "content": f"{strict_prompt}\n\nGUIDE DATA:\n{context}"},
        {"role": "user", "content": text_prompt}
    ]
    
    if images_b64:
        messages[1]["images"] = images_b64

    try:
        response = ollama.chat(
            model='gemma4:e4b', 
            messages=messages,
            options={"temperature": 0.1, "num_ctx": 4096}
        )
        
        content = response['message']['content'].strip()
        # Debugging: Uncomment the line below to see what the AI is actually returning in your terminal
        print(f"DEBUG AI RAW OUTPUT: {content}")
        
        # Strip markdown if present
        clean_json = content.replace("
```json", "").replace("```", "").strip()
        
        return json.loads(clean_json)
        
    except Exception as e:
        print(f"❌ ERROR: Failed to parse AI output. Error: {e}")
        return {
            "severity": "unknown",
            "likely_issue": "Analysis process error",
            "immediate_steps": ["Consult a medical professional immediately.", "Ensure your current location is safe."],
            "seek_help": True,
            "disclaimer": "AI triage could not interpret the input. Seek professional help."
        }

@app.post("/api/analyze")
def api_analyze(payload: SymptomPayload):
    return analyze_symptom(payload.text_prompt, payload.images_b64)

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
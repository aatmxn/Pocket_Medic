import json
import chromadb
from sentence_transformers import SentenceTransformer

def ingest():
    # 1. Setup client and collection
    client = chromadb.PersistentClient(path="./botany_db")
    collection = client.get_or_create_collection(name="survival_guide")
    
    # 2. Load model
    print("Loading model...")
    encoder = SentenceTransformer('all-MiniLM-L6-v2')
    
    # 3. Load data
    print("Loading JSON data...")
    with open('knowledge.json', 'r', encoding='utf-8') as f:
        chunks = json.load(f)
    
    total = len(chunks)
    print(f"✅ Loaded {total} entries. Starting high-speed ingestion...")

    # 4. Process in large batches to maximize GPU/CPU efficiency
    # Larger batch_size = faster, but watch your RAM usage. 2000 is a sweet spot.
    batch_size = 2000
    
    for i in range(0, total, batch_size):
        batch = chunks[i : i + batch_size]
        
        # Prepare lists for batch upsert
        texts = [str(entry.get('content') or entry.get('scientific_name') or "") for entry in batch]
        metas = [{"page": entry.get('page', 0)} for entry in batch]
        ids = [f"chunk_{i+j}" for j in range(len(batch))]
        
        # 5. Batch embedding + upsert
        # ChromaDB's upsert handles the embedding automatically if not provided,
        # but manual batching is much faster.
        collection.upsert(
            documents=texts,
            metadatas=metas,
            ids=ids
        )
        
        percentage = min(100, int((i + len(batch)) / total * 100))
        print(f"✅ Progress: {i + len(batch)} / {total} ({percentage}%)")

    print("🚀 Ingestion complete! The database is ready.")

if __name__ == "__main__":
    ingest()
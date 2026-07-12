/**
 * RAG Service - Pure JavaScript Vector Store Implementation
 * 
 * Bypasses native C++ compilation issues by using a lightweight JSON-based
 * vector store. Uses LangChain.js for loading and chunking, Google Gemini API
 * for generating embeddings, and a pure JS Cosine Similarity implementation.
 */

const path = require('path');
const fs = require('fs');
const config = require('../config');
const { extractTextFromImage } = require('./ocr.service');

// LangChain imports
const { PDFLoader } = require('@langchain/community/document_loaders/fs/pdf');
const { RecursiveCharacterTextSplitter } = require('@langchain/textsplitters');
const { Document } = require('@langchain/core/documents');

// Google Gen AI SDK
const { GoogleGenAI } = require('@google/genai');
const ai = new GoogleGenAI({ apiKey: config.GEMINI_API_KEY });

/**
 * Calculates the cosine similarity between two vectors.
 */
function cosineSimilarity(vecA, vecB) {
  let dotProduct = 0.0;
  let normA = 0.0;
  let normB = 0.0;
  
  for (let i = 0; i < vecA.length; i++) {
    dotProduct += vecA[i] * vecB[i];
    normA += vecA[i] * vecA[i];
    normB += vecB[i] * vecB[i];
  }
  
  if (normA === 0 || normB === 0) return 0;
  return dotProduct / (Math.sqrt(normA) * Math.sqrt(normB));
}

/**
 * Generates an embedding for a given text or array of texts.
 */
async function generateEmbedding(text) {
  try {
    const response = await ai.models.embedContent({
      model: 'gemini-embedding-2',
      contents: text,
    });
    
    if (response.embedding && response.embedding.values) {
      return response.embedding.values;
    }
    if (response.embeddings && response.embeddings[0] && response.embeddings[0].values) {
      return response.embeddings[0].values;
    }
    throw new Error('Invalid embedding response format (no values found)');
  } catch (error) {
    console.error('❌ [RAG Service] Embedding generation failed:', error.message);
    throw error;
  }
}

/**
 * Processes a PDF or Image material, chunks it, generates embeddings,
 * and saves it to a JSON vector store.
 */
async function processDocument(filePath, fileType, userId, materialId) {
  console.log(`[RAG Service] Processing document: ID=${materialId}, Type=${fileType}`);
  
  let rawText = '';
  let docs = [];

  try {
    // 1. Extract Text
    if (fileType === 'pdf') {
      const loader = new PDFLoader(filePath);
      docs = await loader.load();
    } else if (fileType === 'image') {
      rawText = await extractTextFromImage(filePath);
      if (!rawText || rawText.trim() === '') {
        throw new Error('OCR returned no text from the image');
      }
      docs = [new Document({ pageContent: rawText, metadata: { source: filePath } })];
    } else if (fileType === 'docx' || fileType === 'pptx') {
      const officeParser = require('officeparser');
      rawText = await officeParser.parseOffice(filePath);
      if (!rawText || rawText.trim() === '') {
        throw new Error(`Gagal mengekstrak teks dari berkas ${fileType}`);
      }
      docs = [new Document({ pageContent: rawText, metadata: { source: filePath } })];
    } else {
      throw new Error(`Unsupported file type: ${fileType}`);
    }

    if (docs.length === 0) {
      throw new Error('No content could be extracted from the document');
    }

    // 2. Chunk the Documents
    const splitter = new RecursiveCharacterTextSplitter({
      chunkSize: 1000,
      chunkOverlap: 200
    });
    const splitDocs = await splitter.splitDocuments(docs);
    console.log(`[RAG Service] Split document into ${splitDocs.length} chunks`);

    // 3. Generate Embeddings for Chunks (in batches to avoid rate limit)
    const chunksWithEmbeddings = [];
    const batchSize = 5;
    
    for (let i = 0; i < splitDocs.length; i += batchSize) {
      const batch = splitDocs.slice(i, i + batchSize);
      console.log(`[RAG Service] Generating embeddings for batch ${Math.floor(i / batchSize) + 1}/${Math.ceil(splitDocs.length / batchSize)}`);
      
      const batchPromises = batch.map(async (doc) => {
        const embedding = await generateEmbedding(doc.pageContent);
        return {
          pageContent: doc.pageContent,
          metadata: doc.metadata,
          embedding: embedding
        };
      });
      
      const resolvedBatch = await Promise.all(batchPromises);
      chunksWithEmbeddings.push(...resolvedBatch);
    }

    // 4. Save to JSON Vector Store
    const vectorStorePath = path.resolve(config.VECTOR_STORE_PATH);
    if (!fs.existsSync(vectorStorePath)) {
      fs.mkdirSync(vectorStorePath, { recursive: true });
    }
    
    const storeFile = path.join(vectorStorePath, `${materialId}.json`);
    fs.writeFileSync(storeFile, JSON.stringify(chunksWithEmbeddings, null, 2), 'utf-8');
    
    console.log(`✅ [RAG Service] Document processed. Vector store saved: ${storeFile}`);
    return splitDocs.length;
  } catch (error) {
    console.error('❌ [RAG Service] Error processing document:', error);
    throw error;
  }
}

/**
 * Retrieves the top K most similar chunks for a given query.
 */
async function retrieveContext(query, materialId, topK = 4) {
  console.log(`[RAG Service] Retrieving context for query: "${query}" in material ID: ${materialId}`);
  
  try {
    const storeFile = path.join(path.resolve(config.VECTOR_STORE_PATH), `${materialId}.json`);
    if (!fs.existsSync(storeFile)) {
      throw new Error(`Vector store file not found for material ID: ${materialId}`);
    }
    
    // 1. Load store
    const storeData = JSON.parse(fs.readFileSync(storeFile, 'utf-8'));
    
    // 2. Generate embedding for query
    const queryEmbedding = await generateEmbedding(query);
    
    // 3. Calculate similarities
    const scoredChunks = storeData.map(chunk => {
      const score = cosineSimilarity(queryEmbedding, chunk.embedding);
      return {
        pageContent: chunk.pageContent,
        metadata: chunk.metadata,
        score: score
      };
    });
    
    // 4. Sort and take top K
    scoredChunks.sort((a, b) => b.score - a.score);
    const topChunks = scoredChunks.slice(0, topK);
    
    console.log(`[RAG Service] Retrieved ${topChunks.length} relevant chunks`);
    return topChunks.map(chunk => chunk.pageContent).join('\n\n');
  } catch (error) {
    console.error('❌ [RAG Service] Error retrieving context:', error);
    throw error;
  }
}

/**
 * Returns all text chunks for content generation (like full summaries).
 */
async function getAllChunks(materialId) {
  try {
    const storeFile = path.join(path.resolve(config.VECTOR_STORE_PATH), `${materialId}.json`);
    if (!fs.existsSync(storeFile)) {
      throw new Error(`Vector store file not found for material ID: ${materialId}`);
    }
    
    const storeData = JSON.parse(fs.readFileSync(storeFile, 'utf-8'));
    
    // Limit to 50 chunks max to avoid token overflow
    const maxChunks = 50;
    const data = storeData.slice(0, maxChunks);
    
    return data.map(chunk => new Document({
      pageContent: chunk.pageContent,
      metadata: chunk.metadata
    }));
  } catch (error) {
    console.error('❌ [RAG Service] Error fetching all chunks:', error);
    throw error;
  }
}

/**
 * Deletes the vector store file from disk.
 */
async function deleteVectorStore(materialId) {
  try {
    const storeFile = path.join(path.resolve(config.VECTOR_STORE_PATH), `${materialId}.json`);
    if (fs.existsSync(storeFile)) {
      fs.unlinkSync(storeFile);
      console.log(`[RAG Service] Deleted vector store file: ${storeFile}`);
    }
    return true;
  } catch (error) {
    console.error('❌ [RAG Service] Error deleting vector store:', error);
    throw error;
  }
}

module.exports = {
  processDocument,
  retrieveContext,
  getAllChunks,
  deleteVectorStore
};

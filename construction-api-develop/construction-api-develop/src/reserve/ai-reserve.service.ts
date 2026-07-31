import { Injectable } from '@nestjs/common';
import axios from 'axios';
import * as FormData from 'form-data';
import * as fs from 'fs';
import * as path from 'path';

@Injectable()
export class AiReserveService {
  async predictImage(imagePath: string): Promise<{
    label: string;
    confidence: number;
  } | null> {
    try {
      const finalPath = path.isAbsolute(imagePath)
        ? imagePath
        : path.join(process.cwd(), imagePath);

      console.log('🖼️ AI IMAGE PATH:', finalPath);

      if (!fs.existsSync(finalPath)) {
        console.error('❌ Image file not found:', finalPath);
        return null;
      }

      const formData = new FormData();

      formData.append('file', fs.createReadStream(finalPath));

      const response = await axios.post(
        'http://localhost:8000/predict',
        formData,
        {
          headers: formData.getHeaders(),
          timeout: 30000,
        },
      );

      console.log('🤖 RAW AI RESPONSE:', response.data);

      return {
        label:
          response.data.label ??
          response.data.class ??
          response.data.prediction ??
          response.data.defect ??
          'unknown',

        confidence: Number(
          response.data.confidence ??
          response.data.score ??
          response.data.probability ??
          0,
        ),
      };
    } catch (error) {
      console.error('❌ AI prediction error:', error.message);
      return null;
    }
  }
}
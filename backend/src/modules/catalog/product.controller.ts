import { Request, Response } from "express";
import { ok } from "../../shared/http/api-response";
import { ProductService } from "./product.service";

const productService = new ProductService();

export class ProductController {
  async list(request: Request, response: Response) {
    const products = await productService.list({
      category: request.query.category as string | undefined,
      search: request.query.search as string | undefined,
      sort: request.query.sort as "price" | "newest" | "discount" | undefined
    });

    return response.json(ok(products));
  }
}


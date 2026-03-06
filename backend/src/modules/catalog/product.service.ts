import { ProductStatus } from "@prisma/client";
import { prisma } from "../../infrastructure/prisma/prisma";

export class ProductService {
  async list(query: {
    category?: string;
    search?: string;
    sort?: "price" | "newest" | "discount";
  }) {
    return prisma.product.findMany({
      where: {
        status: ProductStatus.ACTIVE,
        category: query.category ? { slug: query.category } : undefined,
        name: query.search ? { contains: query.search, mode: "insensitive" } : undefined
      },
      include: {
        category: true,
        vendor: true
      },
      orderBy:
        query.sort === "price"
          ? { price: "asc" }
          : query.sort === "discount"
            ? { discountPrice: "asc" }
            : { createdAt: "desc" }
    });
  }
}


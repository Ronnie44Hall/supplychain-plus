export class ApiError extends Error {
  constructor(
    public readonly statusCode: number,
    public readonly code: string,
    message: string
  ) {
    super(message);
  }
}

export function ok<T>(data: T, message = "success") {
  return {
    success: true,
    message,
    data
  };
}


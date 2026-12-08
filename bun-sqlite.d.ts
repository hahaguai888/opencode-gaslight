declare module "bun:sqlite" {
  export interface Statement {
    all(...params: any[]): any[]
    get(...params: any[]): any
    run(...params: any[]): any
  }
  export class Database {
    constructor(filename: string, options?: { readonly?: boolean; create?: boolean; readwrite?: boolean })
    prepare(sql: string): Statement
    exec(sql: string): void
    close(): void
  }
}

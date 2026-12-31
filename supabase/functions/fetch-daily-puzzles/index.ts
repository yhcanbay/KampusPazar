// İstenen günün eksik bulmacalarını Coronet'in günlük dosyalarından alır ve
// veritabanına yazar. Yalnız zamanlanmış veritabanı görevi çağırır.

type Game = { id: string; code: string; source_path: string };

type Puzzle = {
  externalId: string;
  difficulty: string;
  puzzleData: Record<string, unknown>;
  solution: number[];
};

const sourceUrl = "https://playcoronet.com";

/** Bir dosyanın ve bir veritabanı isteğinin en uzun süresi. */
const timeoutMs = 10_000;

const sudokuSizes: Record<string, number> = { sudoku: 9, sudoku_mini: 6 };
const sudokuDifficulties = ["easy", "medium", "hard"];
const queensguardDifficulties = [...sudokuDifficulties, "expert"];

Deno.serve(async (request) => {
  const secret = Deno.env.get("CRON_SECRET");
  if (!secret || request.headers.get("x-cron-secret") !== secret) {
    return Response.json({ error: "unauthorized" }, { status: 401 });
  }

  const date = await requestedDate(request);
  if (date === null) {
    return Response.json({ error: "invalid_date" }, { status: 400 });
  }

  try {
    const games = await missingGames(date);
    const results = await Promise.all(
      games.map(async (game) => ({
        code: game.code,
        stored: await fetchAndStore(game, date),
      })),
    );
    return Response.json({
      stored: results.filter((r) => r.stored).map((r) => r.code),
      failed: results.filter((r) => !r.stored).map((r) => r.code),
    });
  } catch (error) {
    console.error(`${date}: ${error}`);
    return Response.json({ error: "database" }, { status: 500 });
  }
});

/** Gövdedeki `{"date": "2026-12-21"}`; başka biçimdeyse `null`. */
async function requestedDate(request: Request): Promise<string | null> {
  try {
    const { date } = await request.json();
    return typeof date === "string" && /^\d{4}-\d{2}-\d{2}$/.test(date)
      ? date
      : null;
  } catch {
    return null;
  }
}

/** O gün için bulmacası olmayan etkin oyunlar. */
async function missingGames(date: string): Promise<Game[]> {
  const [games, puzzles] = await Promise.all([
    database("games?is_active=is.true&select=id,code,source_path"),
    database(`daily_puzzles?puzzle_date=eq.${date}&select=game_id`),
  ]);
  const stored = new Set(
    (await puzzles.json()).map((row: { game_id: string }) => row.game_id),
  );
  return (await games.json()).filter((game: Game) => !stored.has(game.id));
}

/** Bir oyunun hatası ötekileri durdurmasın diye hata dışarı çıkmaz. */
async function fetchAndStore(game: Game, date: string): Promise<boolean> {
  try {
    const response = await fetch(
      sourceUrl + game.source_path.replace("{tarih}", date),
      { signal: AbortSignal.timeout(timeoutMs) },
    );
    if (!response.ok) throw new Error(`kaynak ${response.status} döndü`);

    const puzzle = parsePuzzle(game.code, await response.json());
    await database("rpc/store_daily_puzzle", {
      p_code: game.code,
      p_date: date,
      p_external_id: puzzle.externalId,
      p_difficulty: puzzle.difficulty,
      p_puzzle_data: puzzle.puzzleData,
      p_solution: puzzle.solution,
    });
    return true;
  } catch (error) {
    console.error(`${game.code} ${date}: ${error}`);
    return false;
  }
}

/** Dosyayı denetler; uymayan dosyada hata verir. */
function parsePuzzle(code: string, file: Record<string, unknown>): Puzzle {
  const { id, difficulty, solution } = file;
  check(typeof id === "string" && id.trim() !== "", "id");

  const isQueensguard = code === "queensguard";
  check(
    (isQueensguard ? queensguardDifficulties : sudokuDifficulties)
      .includes(difficulty as string),
    "difficulty",
  );

  return {
    externalId: id as string,
    difficulty: difficulty as string,
    puzzleData: isQueensguard ? queensguardData(file) : sudokuData(code, file),
    solution: solution as number[],
  };
}

function sudokuData(code: string, file: Record<string, unknown>) {
  const { givens, solution } = file;
  const size = sudokuSizes[code];
  check(size !== undefined, "code");
  check(isIntegerList(givens, size * size, 0, size), "givens");
  check(isIntegerList(solution, size * size, 1, size), "solution");
  check(
    givens.every((digit, i) => digit === 0 || digit === solution[i]),
    "solution, givens ile uyuşmuyor",
  );
  return { givens };
}

function queensguardData(file: Record<string, unknown>) {
  const { size, regions, solution } = file;
  check(isInteger(size, 5, 12), "size");
  check(
    isIntegerList(regions, size * size, 0, Number.MAX_SAFE_INTEGER),
    "regions",
  );
  check(isIntegerList(solution, size, 0, size - 1), "solution");
  return { size, regions };
}

function check(condition: boolean, field: string): asserts condition {
  if (!condition) throw new Error(`dosya geçersiz: ${field}`);
}

function isInteger(value: unknown, min: number, max: number): value is number {
  return Number.isInteger(value) && (value as number) >= min &&
    (value as number) <= max;
}

function isIntegerList(
  value: unknown,
  length: number,
  min: number,
  max: number,
): value is number[] {
  return Array.isArray(value) && value.length === length &&
    value.every((item) => isInteger(item, min, max));
}

/** Veritabanının REST adresi; [body] verilirse POST gönderir. */
async function database(path: string, body?: unknown): Promise<Response> {
  const response = await fetch(
    `${Deno.env.get("SUPABASE_URL")}/rest/v1/${path}`,
    {
      method: body === undefined ? "GET" : "POST",
      headers: { "Content-Type": "application/json", ...databaseKey() },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(timeoutMs),
    },
  );
  if (!response.ok) {
    throw new Error(`veritabanı ${response.status}: ${await response.text()}`);
  }
  return response;
}

/**
 * Supabase'in ortama kendiliğinden koyduğu gizli anahtar. Yeni biçimli
 * (`sb_secret_`) anahtar JWT olmadığı için `Authorization` ile gönderilmez.
 */
function databaseKey(): Record<string, string> {
  const secretKeys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
  const key: string = secretKeys.default ??
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  return key.startsWith("sb_secret_")
    ? { apikey: key }
    : { apikey: key, Authorization: `Bearer ${key}` };
}

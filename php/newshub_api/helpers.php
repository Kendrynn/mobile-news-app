<?php

function reply(int $status, array $data): never
{
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function input(): array
{
    $body = json_decode(file_get_contents('php://input'), true);
    if (!is_array($body)) {
        reply(400, ['message' => 'JSON tidak valid']);
    }
    return $body;
}

function field(array $body, string $key): string
{
    return is_string($body[$key] ?? null) ? trim($body[$key]) : '';
}

function query(PDO $db, string $sql, array $params = []): PDOStatement
{
    $stmt = $db->prepare($sql);
    $stmt->execute($params);
    return $stmt;
}

function currentUser(PDO $db, bool $optional = false): ?array
{
    $token = $_SERVER['HTTP_X_AUTH_TOKEN'] ?? '';
    if ($token === '' && $optional) {
        return null;
    }
    if (!preg_match('/^[a-f0-9]{64}$/D', $token)) {
        reply(401, ['message' => 'Silakan login']);
    }

    $user = query(
        $db,
        'SELECT u.id, u.name, u.email, u.role
         FROM users u
         JOIN sessions s ON s.user_id = u.id
         WHERE s.token_hash = ? AND s.expires_at > NOW()',
        [hash('sha256', $token)]
    )->fetch();

    if (!$user) {
        reply(401, ['message' => 'Sesi tidak valid atau berakhir']);
    }
    return $user;
}

function requireRole(PDO $db, string $role): array
{
    $user = currentUser($db);
    if ($user['role'] !== $role) {
        reply(403, ['message' => 'Hak akses ditolak']);
    }
    return $user;
}

function articleSelect(): string
{
    return "SELECT a.*, c.name AS category, u.name AS author,
        (SELECT COUNT(*) FROM reactions r WHERE r.article_id = a.id AND r.reaction_type = 'like') AS likes,
        (SELECT COUNT(*) FROM reactions r WHERE r.article_id = a.id AND r.reaction_type = 'dislike') AS dislikes,
        (SELECT COUNT(*) FROM comments m WHERE m.article_id = a.id) AS comment_count
        FROM articles a
        JOIN categories c ON c.id = a.category_id
        JOIN users u ON u.id = a.author_id";
}

function article(PDO $db, int $id): array
{
    $row = query($db, articleSelect() . ' WHERE a.id = ?', [$id])->fetch();
    if (!$row) {
        reply(404, ['message' => 'Berita tidak ditemukan']);
    }
    return $row;
}

function articleFields(PDO $db, array $body): array
{
    $title = field($body, 'title');
    $content = field($body, 'content');
    $image = field($body, 'image_url');
    $categoryId = (int)($body['category_id'] ?? 0);

    if (mb_strlen($title) < 5 || mb_strlen($title) > 180 || mb_strlen($content) < 20 || mb_strlen($content) > 20000) {
        reply(422, ['message' => 'Judul 5–180 dan isi 20–20000 karakter']);
    }
    if (!query($db, 'SELECT id FROM categories WHERE id = ?', [$categoryId])->fetch()) {
        reply(422, ['message' => 'Kategori tidak valid']);
    }
    if (
        $image !== '' &&
        (strlen($image) > 500 || !filter_var($image, FILTER_VALIDATE_URL) || parse_url($image, PHP_URL_SCHEME) !== 'https')
    ) {
        reply(422, ['message' => 'URL gambar harus HTTPS']);
    }

    return [$categoryId, $title, $content, $image === '' ? null : $image];
}

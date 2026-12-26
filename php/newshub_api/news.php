<?php

if ($action === 'articles') {
    if ($method === 'GET') {
        if ($id > 0) {
            $row = article($db, $id);
            $user = currentUser($db, true);
            $row['my_reaction'] = null;
            $row['bookmarked'] = false;

            if ($user && $user['role'] === 'member') {
                $row['my_reaction'] = query(
                    $db,
                    'SELECT reaction_type FROM reactions WHERE user_id = ? AND article_id = ?',
                    [$user['id'], $id]
                )->fetchColumn() ?: null;

                $row['bookmarked'] = (bool)query(
                    $db,
                    'SELECT 1 FROM bookmarks WHERE user_id = ? AND article_id = ?',
                    [$user['id'], $id]
                )->fetchColumn();
            }

            reply(200, ['data' => $row]);
        }

        $q = trim((string)($_GET['q'] ?? ''));
        $categoryId = (int)($_GET['category_id'] ?? 0);
        $sort = ($_GET['sort'] ?? 'latest') === 'popular' ? 'popular' : 'latest';
        $page = max(1, (int)($_GET['page'] ?? 1));
        $limitParam = (int)($_GET['limit'] ?? 0);

        $where = [];
        $params = [];
        if ($categoryId > 0) {
            $where[] = 'a.category_id = ?';
            $params[] = $categoryId;
        }
        if ($q !== '') {
            $where[] = '(a.title LIKE ? OR a.content LIKE ?)';
            $like = '%' . $q . '%';
            $params[] = $like;
            $params[] = $like;
        }

        $whereSql = $where ? (' WHERE ' . implode(' AND ', $where)) : '';
        $total = (int)query($db, 'SELECT COUNT(*) FROM articles a' . $whereSql, $params)->fetchColumn();
        $orderSql = $sort === 'popular'
            ? ' ORDER BY (likes * 2 + comment_count) DESC, a.id DESC'
            : ' ORDER BY a.id DESC';

        if ($limitParam > 0) {
            $limit = min(50, max(1, $limitParam));
            $offset = ($page - 1) * $limit;
            $rows = attachArticleImages(
                $db,
                query(
                    $db,
                    articleSelect() . $whereSql . $orderSql . " LIMIT $limit OFFSET $offset",
                    $params
                )->fetchAll()
            );
            reply(200, [
                'data' => $rows,
                'meta' => [
                    'page' => $page,
                    'limit' => $limit,
                    'total' => $total,
                    'has_more' => ($offset + count($rows)) < $total,
                ],
            ]);
        }

        $rows = attachArticleImages($db, query($db, articleSelect() . $whereSql . $orderSql, $params)->fetchAll());
        reply(200, [
            'data' => $rows,
            'meta' => [
                'page' => 1,
                'limit' => $total,
                'total' => $total,
                'has_more' => false,
            ],
        ]);
    }

    $user = requireRole($db, 'admin');

    if ($method === 'POST') {
        [$categoryId, $title, $content, $cover, $images] = articleFields($db, input());
        query(
            $db,
            'INSERT INTO articles (category_id, title, content, image_url, author_id) VALUES (?, ?, ?, ?, ?)',
            [$categoryId, $title, $content, $cover, $user['id']]
        );
        $newId = (int)$db->lastInsertId();
        saveArticleImages($db, $newId, $images);
        reply(201, ['data' => article($db, $newId)]);
    }

    if ($id < 1) {
        reply(422, ['message' => 'ID berita wajib']);
    }
    article($db, $id);

    if ($method === 'PUT') {
        [$categoryId, $title, $content, $cover, $images] = articleFields($db, input());
        query(
            $db,
            'UPDATE articles SET category_id = ?, title = ?, content = ?, image_url = ? WHERE id = ?',
            [$categoryId, $title, $content, $cover, $id]
        );
        saveArticleImages($db, $id, $images);
        reply(200, ['data' => article($db, $id)]);
    }

    if ($method === 'DELETE') {
        query($db, 'DELETE FROM articles WHERE id = ?', [$id]);
        reply(200, ['message' => 'Berita dihapus']);
    }
}

if ($action === 'categories') {
    if ($method === 'GET') {
        reply(200, ['data' => query($db, 'SELECT * FROM categories ORDER BY name')->fetchAll()]);
    }

    requireRole($db, 'admin');

    if ($method === 'POST' || $method === 'PUT') {
        $name = field(input(), 'name');
        if (mb_strlen($name) < 2 || mb_strlen($name) > 60) {
            reply(422, ['message' => 'Nama kategori 2–60 karakter']);
        }
        if ($method === 'PUT' && !query($db, 'SELECT id FROM categories WHERE id = ?', [$id])->fetch()) {
            reply(404, ['message' => 'Kategori tidak ditemukan']);
        }

        try {
            if ($method === 'POST') {
                query($db, 'INSERT INTO categories (name) VALUES (?)', [$name]);
            } else {
                query($db, 'UPDATE categories SET name = ? WHERE id = ?', [$name, $id]);
            }
        } catch (PDOException $e) {
            if (($e->errorInfo[1] ?? 0) == 1062) {
                reply(409, ['message' => 'Kategori sudah ada']);
            }
            throw $e;
        }

        reply($method === 'POST' ? 201 : 200, ['message' => 'Kategori disimpan']);
    }

    if ($method === 'DELETE') {
        try {
            $stmt = query($db, 'DELETE FROM categories WHERE id = ?', [$id]);
        } catch (PDOException $e) {
            if (($e->errorInfo[1] ?? 0) == 1451) {
                reply(409, ['message' => 'Kategori masih dipakai berita']);
            }
            throw $e;
        }
        if (!$stmt->rowCount()) {
            reply(404, ['message' => 'Kategori tidak ditemukan']);
        }
        reply(200, ['message' => 'Kategori dihapus']);
    }
}

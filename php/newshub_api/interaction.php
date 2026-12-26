<?php

if ($action === 'comments') {
    if ($method === 'GET') {
        article($db, $id);
        $rows = query(
            $db,
            'SELECT m.*, u.name
             FROM comments m
             JOIN users u ON m.user_id = u.id
             WHERE article_id = ?
             ORDER BY m.id DESC',
            [$id]
        )->fetchAll();
        reply(200, ['data' => $rows]);
    }

    if ($method === 'POST') {
        $user = requireRole($db, 'member');
        article($db, $id);
        $text = field(input(), 'comment');
        if (mb_strlen($text) < 1 || mb_strlen($text) > 1000) {
            reply(422, ['message' => 'Komentar 1–1000 karakter']);
        }
        query($db, 'INSERT INTO comments (user_id, article_id, comment) VALUES (?, ?, ?)', [$user['id'], $id, $text]);
        reply(201, ['message' => 'Komentar dikirim']);
    }

    if ($method === 'DELETE') {
        // ID di sini adalah ID komentar, bukan ID artikel.
        $user = currentUser($db);
        $comment = query($db, 'SELECT user_id FROM comments WHERE id = ?', [$id])->fetch();
        if (!$comment) {
            reply(404, ['message' => 'Komentar tidak ditemukan']);
        }
        if ($user['role'] !== 'admin' && (int)$user['id'] !== (int)$comment['user_id']) {
            reply(403, ['message' => 'Bukan komentar Anda']);
        }
        query($db, 'DELETE FROM comments WHERE id = ?', [$id]);
        reply(200, ['message' => 'Komentar dihapus']);
    }
}

if ($action === 'reactions' && $method === 'PUT') {
    $user = requireRole($db, 'member');
    article($db, $id);
    $type = field(input(), 'reaction_type');
    if (!in_array($type, ['like', 'dislike', 'none'], true)) {
        reply(422, ['message' => 'Reaksi tidak valid']);
    }

    if ($type === 'none') {
        query($db, 'DELETE FROM reactions WHERE user_id = ? AND article_id = ?', [$user['id'], $id]);
    } else {
        query(
            $db,
            'INSERT INTO reactions (user_id, article_id, reaction_type)
             VALUES (?, ?, ?)
             ON DUPLICATE KEY UPDATE reaction_type = ?',
            [$user['id'], $id, $type, $type]
        );
    }

    reply(200, ['message' => 'Reaksi diperbarui']);
}

if ($action === 'bookmarks') {
    $user = requireRole($db, 'member');

    if ($method === 'GET') {
        $rows = attachArticleImages(
            $db,
            query(
                $db,
                articleSelect() . ' JOIN bookmarks b ON b.article_id = a.id WHERE b.user_id = ? ORDER BY a.id DESC',
                [$user['id']]
            )->fetchAll()
        );
        reply(200, ['data' => $rows]);
    }

    article($db, $id);

    if ($method === 'PUT') {
        query($db, 'INSERT IGNORE INTO bookmarks (user_id, article_id) VALUES (?, ?)', [$user['id'], $id]);
        reply(200, ['message' => 'Berita disimpan']);
    }

    if ($method === 'DELETE') {
        query($db, 'DELETE FROM bookmarks WHERE user_id = ? AND article_id = ?', [$user['id'], $id]);
        reply(200, ['message' => 'Bookmark dihapus']);
    }
}

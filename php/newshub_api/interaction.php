<?php

if ($action === 'comments') {
    if ($method === 'GET') {
        article($db, $id);
        $user = currentUser($db, true);
        $userId = $user ? (int)$user['id'] : 0;
        $rows = query(
            $db,
            'SELECT m.*, u.name,
               (SELECT COUNT(*) FROM comment_likes cl WHERE cl.comment_id = m.id) AS likes,
               EXISTS(
                 SELECT 1 FROM comment_likes cl WHERE cl.comment_id = m.id AND cl.user_id = ?
               ) AS liked
             FROM comments m
             JOIN users u ON m.user_id = u.id
             WHERE m.article_id = ?
             ORDER BY m.id DESC',
            [$userId, $id]
        )->fetchAll();
        foreach ($rows as &$row) {
            $row['likes'] = (int)$row['likes'];
            $row['liked'] = (bool)$row['liked'];
        }
        unset($row);
        reply(200, ['data' => $rows]);
    }

    if ($method === 'POST') {
        $user = requireRole($db, 'member');
        article($db, $id);
        $body = input();
        $text = field($body, 'comment');
        if (mb_strlen($text) < 1 || mb_strlen($text) > 1000) {
            reply(422, ['message' => 'Komentar 1–1000 karakter']);
        }

        $replyTargetUserId = 0;
        $parentId = (int)($body['parent_id'] ?? 0);
        if ($parentId > 0) {
            $parent = query(
                $db,
                'SELECT id, parent_id, user_id FROM comments WHERE id = ? AND article_id = ?',
                [$parentId, $id]
            )->fetch();
            if (!$parent) {
                reply(404, ['message' => 'Komentar yang dibalas tidak ditemukan']);
            }
            $replyTargetUserId = (int)$parent['user_id'];
            // Jaga struktur tetap 1 tingkat agar tampilan diskusi rapi.
            $parentId = $parent['parent_id'] ? (int)$parent['parent_id'] : (int)$parent['id'];
        } else {
            $parentId = null;
        }

        query(
            $db,
            'INSERT INTO comments (user_id, article_id, parent_id, comment) VALUES (?, ?, ?, ?)',
            [$user['id'], $id, $parentId, $text]
        );
        $newCommentId = (int)$db->lastInsertId();

        if ($replyTargetUserId > 0 && $replyTargetUserId !== (int)$user['id']) {
            $msg = $user['name'] . ' membalas komentar Anda';
            query(
                $db,
                'INSERT INTO notifications (user_id, actor_id, article_id, comment_id, message)
                 VALUES (?, ?, ?, ?, ?)',
                [$replyTargetUserId, $user['id'], $id, $newCommentId, $msg]
            );
        }

        reply(201, ['message' => $parentId ? 'Balasan dikirim' : 'Komentar dikirim']);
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

if ($action === 'comment_likes' && $method === 'PUT') {
    $user = requireRole($db, 'member');
    if (!query($db, 'SELECT id FROM comments WHERE id = ?', [$id])->fetch()) {
        reply(404, ['message' => 'Komentar tidak ditemukan']);
    }

    $exists = query(
        $db,
        'SELECT 1 FROM comment_likes WHERE user_id = ? AND comment_id = ?',
        [$user['id'], $id]
    )->fetchColumn();

    if ($exists) {
        query($db, 'DELETE FROM comment_likes WHERE user_id = ? AND comment_id = ?', [$user['id'], $id]);
        reply(200, ['message' => 'Like komentar dibatalkan', 'liked' => false]);
    }

    query($db, 'INSERT INTO comment_likes (user_id, comment_id) VALUES (?, ?)', [$user['id'], $id]);
    reply(200, ['message' => 'Komentar disukai', 'liked' => true]);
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

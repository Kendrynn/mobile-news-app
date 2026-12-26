<?php

if ($action === 'notifications') {
    $user = currentUser($db);

    if ($method === 'GET') {
        $rows = query(
            $db,
            'SELECT n.*, u.name AS actor_name, a.title AS article_title, c.comment AS reply_text
             FROM notifications n
             JOIN users u ON n.actor_id = u.id
             JOIN articles a ON n.article_id = a.id
             JOIN comments c ON n.comment_id = c.id
             WHERE n.user_id = ?
             ORDER BY n.id DESC
             LIMIT 50',
            [$user['id']]
        )->fetchAll();

        foreach ($rows as &$row) {
            $row['id'] = (int)$row['id'];
            $row['user_id'] = (int)$row['user_id'];
            $row['actor_id'] = (int)$row['actor_id'];
            $row['article_id'] = (int)$row['article_id'];
            $row['comment_id'] = (int)$row['comment_id'];
            $row['is_read'] = (bool)$row['is_read'];
        }
        unset($row);

        $unread = (int)query(
            $db,
            'SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0',
            [$user['id']]
        )->fetchColumn();

        reply(200, ['data' => $rows, 'unread_count' => $unread]);
    }

    if ($method === 'PUT') {
        if ($id > 0) {
            query(
                $db,
                'UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
                [$id, $user['id']]
            );
        } else {
            query(
                $db,
                'UPDATE notifications SET is_read = 1 WHERE user_id = ?',
                [$user['id']]
            );
        }
        reply(200, ['message' => 'Notifikasi ditandai sudah dibaca']);
    }
}

# frozen_string_literal: true

# The event was listed by post id; now its topic is chosen. Only one fits, so
# a longer list keeps the first event that still exists.
class ChooseEventSignupByTopic < ActiveRecord::Migration[7.2]
  def up
    # data_type 30 is topic
    execute <<~SQL
      INSERT INTO site_settings (name, data_type, value, created_at, updated_at)
      SELECT 'nautas_event_signup_topic', 30, posts.topic_id::text, NOW(), NOW()
        FROM site_settings
       CROSS JOIN LATERAL unnest(string_to_array(value, '|')) WITH ORDINALITY AS listed(post_id, position)
        JOIN posts ON posts.id::text = listed.post_id
       WHERE name = 'nautas_event_signup_post_ids'
       ORDER BY listed.position
       LIMIT 1
      ON CONFLICT (name) DO NOTHING
    SQL

    execute "DELETE FROM site_settings WHERE name = 'nautas_event_signup_post_ids'"
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end

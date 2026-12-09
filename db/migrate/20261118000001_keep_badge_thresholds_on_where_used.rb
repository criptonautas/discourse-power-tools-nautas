# frozen_string_literal: true

# jtech_badge_thresholds used to default to on, so a forum installing the
# plugin had core's badge ladders lowered without asking. It now defaults to
# off. A site already running Jtech kept the old default without storing it;
# store it on so nothing changes there.
class KeepBadgeThresholdsOnWhereUsed < ActiveRecord::Migration[7.2]
  # Power Tools Nautas: badge thresholds always defaulted to off here, so
  # there is no old default to keep. Upstream's body would switch them on.
  def up
  end

  def down
  end
end

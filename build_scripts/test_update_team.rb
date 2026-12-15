# frozen_string_literal: true

require "minitest/autorun"
require_relative "update_team"

class TeamTest < Minitest::Test
  def setup
    @config = {
      "groups" => [{ "title" => "Team", "members" => [{ "login" => "Lead", "role" => "Founder" }] }],
      "additional" => ["Past"],
      "aliases" => { "former" => "current", "old-lead" => "lead" },
      "names" => { "current" => "Zoë" },
      "exclude" => ["service"]
    }
  end

  def test_reads_all_pages_and_skips_bots
    pages = [
      [{ "type" => "User", "login" => "one" }, { "type" => "Bot", "login" => "robot" }],
      [{ "type" => "User", "login" => "two" }]
    ]
    assert_equal %w[one two], Team.user_logins(pages)
  end

  def test_preserves_roles_and_combines_aliases_independently_of_rank
    logins = %w[Current former Old-Lead LEAD Service alice ALICE]
    groups = Team.build(@config, logins)
    assert_equal groups, Team.build(@config, logins.reverse)
    assert_equal [{ "name" => "Lead", "role" => "Founder" }], groups.first["members"]
    assert_equal ["ALICE", "Past", "Zoë"], groups.last["members"].map { |member| member["name"] }
  end

  def test_rejects_empty_and_invalid_data
    assert_raises(RuntimeError) { Team.build(@config, []) }
    assert_raises(RuntimeError) { Team.user_logins([{ "message" => "API error" }]) }
    assert_raises(RuntimeError) { Team.user_logins([[{ "type" => "User", "login" => "" }]]) }
  end
end

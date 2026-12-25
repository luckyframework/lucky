class Lucky::FlashStore
  SESSION_KEY = "_flash"
  alias Key = String | Symbol

  @received_from_session : Bool = false
  private getter flashes = {} of String => String
  private getter discard = [] of String

  delegate any?, each, empty?, to: flashes

  def self.from_session(session : Lucky::Session) : Lucky::FlashStore
    new.from_session(session)
  end

  def from_session(session : Lucky::Session) : Lucky::FlashStore
    session.get?(SESSION_KEY).try do |json|
      JSON.parse(json).as_h.each do |key, value|
        @received_from_session = true
        set(key, value.as_s)
      end
    end
    self
  rescue ex : JSON::ParseException
    raise Lucky::InvalidFlashJSONError.new(session.get?(SESSION_KEY), cause: ex)
  end

  def keep : Nil
    discard.clear
  end

  {% for shortcut in [:failure, :info, :success] %}
    def {{ shortcut.id }} : String
      get?(:{{ shortcut.id }}) || ""
    end

    def {{ shortcut.id }}? : String?
      get?(:{{ shortcut.id }})
    end

    def {{ shortcut.id }}=(message : String) : String
      set(:{{ shortcut.id }}, message)
    end
  {% end %}

  def to_json : String
    flashes.reject(discard).to_json
  end

  def clear : Nil
    flashes.clear
    discard.clear
  end

  def set(key : Key, value : String) : String
    @updated = true
    discard << key.to_s
    flashes[key.to_s] = value
  end

  def get(key : Key) : String
    flashes[key.to_s]
  end

  def get?(key : Key) : String?
    flashes[key.to_s]?
  end

  # We only want to update the sessions if we received flashes from the session of if we have flashes that are meant to be stored in the session.
  # If we don't do this, we will end up setting an empty flash in the session on every request, which is not what we want.
  # An improvement might be to compare if the flashes have changed, but we modify the flashes in place, so we can't easily compare them.
  def updated? : Bool
    @received_from_session || flashes.reject(discard).present?
  end
end

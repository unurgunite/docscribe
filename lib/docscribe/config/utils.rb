# frozen_string_literal: true

module Docscribe
  # Internal config utility methods.
  class Config
    private

    # Fetch a boolean method-level override for a given scope/visibility pair.
    #
    # @private
    # @param [Symbol] scope :instance or :class
    # @param [Symbol] vis :public, :protected, or :private
    # @param [String] key override key
    # @param [Boolean] default fallback value
    # @return [Boolean]
    def method_override_bool(scope, vis, key, default:)
      node = raw.dig('methods', scope_to_key(scope), vis.to_s, key)
      node.nil? ? default : !!node
    end

    # Fetch a string method-level override for a given scope/visibility pair.
    #
    # @private
    # @param [Symbol] scope :instance or :class
    # @param [Symbol] vis :public, :protected, or :private
    # @param [String] key override key
    # @param [String] default fallback value
    # @return [String]
    def method_override_str(scope, vis, key, default:)
      node = raw.dig('methods', scope_to_key(scope), vis.to_s, key)
      node.nil? ? default : node.to_s
    end

    # Fetch a boolean config value by nested path with a default fallback.
    #
    # @private
    # @param [Array<String>] path nested config keys
    # @param [Boolean] default fallback value
    # @return [Boolean]
    def fetch_bool(path, default)
      node = raw
      path.each { |k| node = node[k] if node }
      node.nil? ? default : !!node
    end

    # Convert an internal scope symbol into the config key used under `methods`.
    #
    # @private
    # @param [Symbol] scope :instance or :class
    # @return [String]
    def scope_to_key(scope)
      scope == :class ? 'class' : 'instance'
    end

    # Check whether any pattern matches the given text.
    #
    # @private
    # @param [Array<String>] patterns filter patterns to match
    # @param [String] text text to test against patterns
    # @return [Boolean]
    def matches_any?(patterns, text)
      patterns.any? { |pat| match_pattern?(pat, text) }
    end

    # Match a method filter pattern against a method ID.
    #
    # Supports:
    # - `/regex/`
    # - shell-style glob patterns (with `/` translated to `#` since method IDs use `#`)
    #
    # @private
    # @param [String] pattern filter pattern to match
    # @param [String] text method ID to test
    # @return [Boolean]
    def match_pattern?(pattern, text)
      if pattern.start_with?('/') && pattern.end_with?('/') && pattern.length >= 2
        Regexp.new(pattern[1..-2]).match?(text) # steep:ignore
      elsif pattern.count('*?[{').zero?
        File.fnmatch?("*#{pattern.tr('/', '#')}*", text, File::FNM_EXTGLOB)
      else
        File.fnmatch?(pattern.tr('/', '#'), text, File::FNM_EXTGLOB)
      end
    end

    # Recursively convert hash keys to strings.
    #
    # `Config.new` receives overrides as Ruby keyword arguments (symbol keys)
    # while the defaults and every reader use string keys, so mixed hashes would
    # silently keep the default value instead of the override.
    #
    # @private
    # @param [Hash<Object, Object>] hash the hash to normalize
    # @return [Hash<String, ::Object>]
    def stringify_keys(hash)
      hash.each_with_object({}) do |(key, value), out|
        out[key.to_s] = value.is_a?(Hash) ? stringify_keys(value) : value
      end
    end

    # Deep-merge two hashes, preferring values from the second hash.
    #
    # Nested hashes are merged recursively; non-hash values are replaced.
    #
    # @private
    # @param [Hash<Object, Object>] hash1 base hash
    # @param [Hash<::Object, ::Object>, nil] hash2 override hash
    # @return [Hash<::Object, ::Object>]
    def deep_merge(hash1, hash2)
      return hash1 unless hash2

      hash1.merge(hash2) do |_, v1, v2|
        if v1.is_a?(Hash) && v2.is_a?(Hash)
          deep_merge(v1, v2)
        else
          v2
        end
      end
    end
  end
end

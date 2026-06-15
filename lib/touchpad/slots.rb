require "thread"

module Touchpad
  # Maps fingers to a fixed set of slots (0..SLOT_COUNT-1) and yields each
  # slot's full desired state every frame — the state-sync protocol.
  #
  # Why: Sonic Pi's live_loop/sync drops messages that arrive while the
  # loop body is busy, so event protocols (note_on/note_off) leak notes
  # under rapid multitouch. Streaming idempotent per-slot state instead
  # means a lost message is repaired by the next frame.
  #
  #   Slots.new(Stream.new).each_state do |states|
  #     states.each do |slot, finger|
  #       # finger is a Finger while held, nil while in the release window
  #     end
  #   end
  #
  # Releases are re-yielded (finger = nil) for RELEASE_RESEND_S, driven by
  # an internal ticker so they keep flowing even after frames stop. A slot
  # is not reused until its release window has passed, so a late "off"
  # can never kill a new note.
  class Slots
    SLOT_COUNT       = 10
    RELEASE_RESEND_S = 0.3
    TICK_S           = 1.0 / 60

    def initialize(source, slot_count: SLOT_COUNT)
      @source = source
      @slot_count = slot_count
    end

    def each_state
      queue = Queue.new
      Thread.new do
        @source.each_frame { |frame| queue << frame }
        queue << :eof
      end
      Thread.new do
        loop do
          sleep TICK_S
          queue << :tick
        end
      end

      slot_by_id = {} # finger id => slot
      releasing  = {} # slot => resend deadline

      loop do
        item = queue.pop
        break if item == :eof

        t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        releasing.delete_if { |_slot, deadline| t > deadline }

        if item == :tick
          yield releasing.keys.map { |slot| [slot, nil] }.to_h if releasing.any?
          next
        end

        touching = {}
        item.each { |f| touching[f.id] = f if f.touching? }

        # Lifted fingers: free the id, start the slot's release window
        (slot_by_id.keys - touching.keys).each do |id|
          releasing[slot_by_id.delete(id)] = t + RELEASE_RESEND_S
        end

        # New fingers: lowest slot that is neither held nor releasing
        touching.each_key do |id|
          next if slot_by_id.key?(id)
          used = slot_by_id.values + releasing.keys
          slot = (0...@slot_count).find { |s| !used.include?(s) }
          slot_by_id[id] = slot if slot # more fingers than slots: ignore extras
        end

        states = {}
        touching.each { |id, f| states[slot_by_id[id]] = f if slot_by_id[id] }
        releasing.each_key { |slot| states[slot] = nil }
        yield states if states.any?
      end

      # Source ended — push releases for whatever was still held
      yield slot_by_id.values.map { |slot| [slot, nil] }.to_h if slot_by_id.any?
    end
  end
end

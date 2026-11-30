package hub

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"strings"
	"unicode/utf8"

	"github.com/keyhmoham/aseman/gateway/internal/unified"
)

// PollReq is a poll the person wants to send.
type PollReq struct {
	Question      string
	Answers       []string
	MaxSelections int  // 0: one
	Hidden        bool // results hidden until the poll ends
}

const (
	defaultPollMaxOptions = 12
	defaultPollOptionLen  = 100
	maxPollQuestion       = 300
)

func randomID() string {
	b := make([]byte, 8)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

// pollStartContent checks a poll against what the room's bridge declares it takes
// and builds the event content. A room that declares nothing is text only.
func pollStartContent(declared bool, caps unified.Caps, req PollReq) (map[string]any, error) {
	if !declared || !caps.Poll {
		return nil, fmt.Errorf("%w: polls", ErrNotAllowed)
	}
	question := strings.TrimSpace(req.Question)
	if question == "" || utf8.RuneCountInString(question) > maxPollQuestion {
		return nil, ErrEmpty
	}
	maxOpts, optLen := caps.PollMaxOptions, caps.PollOptionMaxLength
	if maxOpts <= 0 {
		maxOpts = defaultPollMaxOptions
	}
	if optLen <= 0 {
		optLen = defaultPollOptionLen
	}
	var answers []map[string]any
	seen := map[string]bool{}
	for _, a := range req.Answers {
		a = strings.TrimSpace(a)
		if a == "" {
			continue
		}
		if utf8.RuneCountInString(a) > optLen {
			return nil, fmt.Errorf("%w: an option is longer than %d characters", ErrTooLong, optLen)
		}
		if seen[strings.ToLower(a)] {
			return nil, fmt.Errorf("%w: two options are the same", ErrBadTxn)
		}
		seen[strings.ToLower(a)] = true
		answers = append(answers, map[string]any{"id": randomID(), "org.matrix.msc1767.text": a})
	}
	if len(answers) < 2 || len(answers) > maxOpts {
		return nil, fmt.Errorf("%w: a poll needs 2 to %d options", ErrBadTxn, maxOpts)
	}
	max := req.MaxSelections
	if max <= 0 {
		max = 1
	}
	if max > len(answers) {
		max = len(answers)
	}
	if caps.PollMultipleOnly && max < 2 {
		max = len(answers)
	}
	kind := "org.matrix.msc3381.poll.disclosed"
	if req.Hidden {
		if !caps.PollHiddenVotes {
			return nil, fmt.Errorf("%w: hidden results", ErrNotAllowed)
		}
		kind = "org.matrix.msc3381.poll.undisclosed"
	}
	return map[string]any{
		"org.matrix.msc1767.text": question,
		"org.matrix.msc3381.poll.start": map[string]any{
			"kind":           kind,
			"max_selections": max,
			"question":       map[string]any{"org.matrix.msc1767.text": question},
			"answers":        answers,
		},
	}, nil
}

// StartPoll sends a poll to a chat whose bridge says it takes polls.
func (u *User) StartPoll(ctx context.Context, chatID string, req PollReq) (string, error) {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return "", err
	}
	declared := rm.info.Features != nil
	content, err := pollStartContent(declared, rm.info.Caps(), req)
	if err != nil {
		return "", err
	}
	return u.mx.Send(ctx, roomID, "org.matrix.msc3381.poll.start", newTxn(), content)
}

// voteContent checks a vote against the poll and builds the response content.
func voteContent(m *unified.Message, pollID string, answers []string) (map[string]any, error) {
	if m == nil || m.Poll == nil {
		return nil, ErrNoSuchChat
	}
	if m.Poll.Ended {
		return nil, fmt.Errorf("%w: the poll has ended", ErrNotAllowed)
	}
	if len(answers) > m.Poll.MaxSelections {
		return nil, fmt.Errorf("%w: choose at most %d", ErrBadTxn, m.Poll.MaxSelections)
	}
	known := map[string]bool{}
	for _, a := range m.Poll.Answers {
		known[a.ID] = true
	}
	seen := map[string]bool{}
	for _, a := range answers {
		if !known[a] {
			return nil, fmt.Errorf("%w: not an option of this poll", ErrBadTxn)
		}
		if seen[a] {
			return nil, fmt.Errorf("%w: an option twice", ErrBadTxn)
		}
		seen[a] = true
	}
	if answers == nil {
		answers = []string{}
	}
	return map[string]any{
		"m.relates_to":                     map[string]any{"rel_type": "m.reference", "event_id": pollID},
		"org.matrix.msc3381.poll.response": map[string]any{"answers": answers},
	}, nil
}

// Vote sets the person's vote on a poll (an earlier vote is replaced; no answers
// takes the vote back).
func (u *User) Vote(ctx context.Context, chatID, pollID string, answers []string) error {
	u.touch()
	rm, roomID, err := u.roomFor(chatID)
	if err != nil {
		return err
	}
	u.mu.Lock()
	m, _ := rm.agg.Message(pollID)
	var snapshot *unified.Message
	if m != nil {
		cp := *m
		if m.Poll != nil {
			p := *m.Poll
			p.Answers = append([]unified.PollAnswer(nil), m.Poll.Answers...)
			cp.Poll = &p
		}
		snapshot = &cp
	}
	u.mu.Unlock()
	content, err := voteContent(snapshot, pollID, answers)
	if err != nil {
		return err
	}
	_, err = u.mx.Send(ctx, roomID, "org.matrix.msc3381.poll.response", newTxn(), content)
	return err
}

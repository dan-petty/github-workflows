# Design

## Context

Copier renders the old release with the `_exclude` of the new release, so a question that the new release adds has no value in that render.

## Goals / Non-Goals

Goal: an update from any release writes no conflict into a file that the template keeps by default. Non-goal: change Copier.

## Decisions

Use `{% if <answer> is false %}`: a missing value and `true` keep the file, and only `false` omits it. This matches the default of each question.

## Risks / Trade-offs

A future question with default `false` must keep the form `not <answer>`. The comment of `_exclude` says so.

## Open Questions

None.

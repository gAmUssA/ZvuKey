from collections import Counter

import pytest

from english_review import prompts, review_examples


def test_corpus_has_independent_controls_and_balanced_rates():
    cases = list(prompts())
    assert Counter(case.group for case in cases) == {
        "control": 84,
        "english": 12,
        "stress": 12,
        "request": 36,
        "varied": 144,
    }
    assert all(case.text and case.reference for case in cases)
    assert {case.voice for case in cases if case.group != "english"} == {"Milena"}
    assert {case.voice for case in cases if case.group == "english"} == {"Samantha"}
    varied = [case for case in cases if case.group == "varied"]
    assert len({case.source for case in varied}) == 144
    assert all(case.source and case.author for case in varied)
    assert Counter(case.rate for case in varied) == {155: 48, 170: 48, 185: 48}
    assert [case.rate for case in cases[:3]] == [145, 166, 188]
    assert [case.rate for case in cases[12:15]] == [179, 153, 170]


def test_speech_and_reference_are_distinct_for_phonetic_stress():
    clean, stress, request = review_examples("paired|Check the link|Чек зе линк")
    assert clean.text == request.text == stress.reference == "Check the link"
    assert stress.text == "Чек зе линк"
    assert clean.voice == "Samantha"
    assert request.voice == stress.voice == "Milena"


@pytest.mark.parametrize(
    "line", ["other|test", "request|", "paired|one", "control|a|b"]
)
def test_rejects_unknown_or_incomplete_prompts(line: str):
    with pytest.raises(ValueError):
        list(review_examples(line))

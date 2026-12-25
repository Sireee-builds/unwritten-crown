"""Who of Valedorn wears what: the colours of each part (tools/people_zones.py).

No drawing is worn by more than two citizens, in different clothes, one of them in
the city and the other far out in the country. Guards wear their gate's uniform.
"""
DRESS = {
    # in the city
    "city_bard": {"hair": "2e211c", "vest": "8e2c3c", "shirt": "e6dcc4", "legs": "2f3f63"},
    "market_toys": {"coat": "3f7264", "cap": "a03c34", "patch": "d9b04c", "legs": "5b4a3c"},
    "castle_maid": {"scarf": "ece6da", "top": "3b4f7d", "skirt": "2f3a5a"},
    "castle_priest": {"coat": "5b3a72", "trim": "d6d6de", "legs": "38323c"},
    # out in the country
    "fields_farmer": {"hair": "c79a4a", "vest": "61703a", "shirt": "cfae78", "legs": "74573a", "skin": "d49468"},
    "fen_fisher": {"coat": "4c6a86", "cap": "2f3d58", "patch": "b9a27c", "legs": "46505a"},
    "fields_pilgrim": {"scarf": "d8cfbe", "top": "857a9a", "skirt": "5f5573", "apron": "a9977c", "skin": "a86f4c"},
    "oreham_smith": {"scarf": "a5402e", "top": "4b5364", "apron": "8a5a36", "knot": "e0cfa4"},
    "fen_gravekeeper": {"coat": "4d5a4c", "trim": "8b7a58", "legs": "3b352e", "skin": "dcc0a8"},
    "crown_ghost": {"coat": "9db4cc", "trim": "e4e8ee", "hair": "c9d0da", "skin": "dfe6ee"},
    "peak_hunter": {"coat": "7690a6", "cap": "6d4b30", "scarf": "dcdcd4", "legs": "54402f"},
    "crown_scholar": {"coat": "74703e", "hair": "8a4b28", "fur": "d8c7a2"},
    "burnt_farmer": {"hair": "4b3426", "vest": "55688a", "shirt": "bfa680", "legs": "54483e"},
    "fields_miller_wife": {"top": "3f679c", "skirt": "946a38", "apron": "d8c8a6", "scarf": "e79a4a"},
    "mine_foreman": {"coat": "84492a", "vest": "b98f38", "legs": "4d5148"},
    "fen_witch": {"coat": "3f6240", "trim": "c9bd98", "hair": "8d8a72"},
    "ash_wanderer": {"coat": "8c9096", "skirt": "63676f"},
    "ash_smith": {"shirt": "8f3a28", "vest": "4f5a66"},
    "fen_scholar": {"coat": "7c5a34", "trim": "4c7058"},
}

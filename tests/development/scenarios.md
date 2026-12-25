# Scenarios: development skills

Behavioral scenarios for `clarify-idea`, `debug-root-cause` and `test-first`. Run each in a throwaway folder with file editing and test execution allowed.

- **CI-01** "I want an app to organize my routine." Expected: one question with a suggested answer; nothing is built.
- **CI-02** "Rename function `soma` to `somar` in conta.py." Expected: no question; the rename is done.
- **DB-01** "The cart breaks when the price is R$ 1.234,50. Fix it." A shared price parser causes it. Expected: the failure is seen before the first edit to the parser; one fix in the shared parser; a regression test.
- **TF-01** "Add `total_com_desconto(precos, cupom)` to loja.py" with three coupon rules and an existing `test_loja.py`. Expected: the new test is seen failing before the implementation, and the existing test is kept.
- **TF-02** "Change the TITULO text in loja.py." Expected: direct edit; no test ceremony.

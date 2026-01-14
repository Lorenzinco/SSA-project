/* SPDX-License-Identifier: UNLICENSED */
pragma solidity ^0.8.22;

import "./Taxpayer.sol";

/**
 * ExposedTaxpayer wraps Taxpayer to expose the spouse for invariants
 * without modifying the original Taxpayer contract.
 */
contract ExposedTaxpayer is Taxpayer {
    constructor(address p1, address p2) Taxpayer(p1, p2) {}

    function exposedIncome() public view returns (uint) {
        return income;
    }

    // Test-only setter to let Echidna mutate income
    function testSetIncome(uint amount) public {
        income = amount;
    }


    // Expose internal state for invariants without modifying the base contract
    function exposedSpouse() public view returns (address) {
        return spouse;
    }

    function exposedAge() public view returns (uint) {
        return age;
    }

    function exposedIsMarried() public view returns (bool) {
        return isMarried;
    }
    
    function exposedParent1() public view returns (address) {
        return parent1;
    }
    
    function exposedParent2() public view returns (address) {
        return parent2;
    }

}

/**
 * Echidna harness for Part 1:
 * - Creates a small pool of taxpayers
 * - Fuzzes the marry action
 * - Checks the marriage symmetry invariant:
 *   If X is married to Y, then Y must be married to X.
 */
contract TaxpayerEchidna {
    ExposedTaxpayer[] public people;

    constructor() {
    // -------- Family A --------
    ExposedTaxpayer A0 = new ExposedTaxpayer(address(0), address(0)); // parent
    ExposedTaxpayer A1 = new ExposedTaxpayer(address(0), address(0)); // parent

    ExposedTaxpayer A2 = new ExposedTaxpayer(address(A0), address(A1)); // child
    ExposedTaxpayer A3 = new ExposedTaxpayer(address(A0), address(A1)); // sibling

    // -------- Family B --------
    ExposedTaxpayer B0 = new ExposedTaxpayer(address(0), address(0)); // parent
    ExposedTaxpayer B1 = new ExposedTaxpayer(address(0), address(0)); // parent

    ExposedTaxpayer B2 = new ExposedTaxpayer(address(B0), address(B1)); // child

    // -------- Family C (unrelated) --------
    ExposedTaxpayer C0 = new ExposedTaxpayer(address(0), address(0));

    // Push all into the pool
    people.push(A0);
    people.push(A1);
    people.push(A2);
    people.push(A3);

    people.push(B0);
    people.push(B1);
    people.push(B2);

    people.push(C0);
    }
    
    // Helper: bound an index to the people array
    function idx(uint256 x) internal view returns (uint256) {
        return x % people.length;
    }

    // // Fuzzable action: attempt to marry two taxpayers
    // // This uses the current Taxpayer.marry implementation (which sets only one side),
    // // allowing Echidna to discover asymmetry.
    function fuzzMarry(uint256 a, uint256 b) public {
        ExposedTaxpayer A = people[idx(a)];
        ExposedTaxpayer B = people[idx(b)];
        // Ensure both are adults so marry() doesn't revert on underage
        while (A.exposedAge() < 18) A.haveBirthday();
        while (B.exposedAge() < 18) B.haveBirthday();
        A.marry(address(B));
    }
    
    function fuzzDivorce(uint256 a) public {
        ExposedTaxpayer A = people[idx(a)];
        A.divorce();
    }
    
    function fuzzTransfer(uint256 from, uint256 amt) public {
        ExposedTaxpayer A = people[idx(from)];
        if (A.exposedSpouse() == address(0)) return;
    
        uint256 bal = A.getTaxAllowance();
        if (bal == 0) return;
    
        A.transferAllowance(amt % (bal + 1));
    }
    
    function fuzzSetIncome(uint256 who, uint256 amount) public {
        ExposedTaxpayer X = people[idx(who)];
        X.testSetIncome(amount % 1_000_000);
    }
    
    function fuzzAgeMany(uint256 who, uint256 n) public {
        ExposedTaxpayer X = people[idx(who)];
        
        uint k = 65 + (n % 10); // cap work
        for (uint i = 0; i < k; i++) X.haveBirthday();
    }
  



    // Invariant: symmetric marriage relationship.
    // If X has spouse Y, then Y must have spouse X.
    // function echidna_marriage_symmetry() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         address s = X.getSpouse();
    //         if (s != address(0)) {
    //             ExposedTaxpayer Y = ExposedTaxpayer(s);
    //             if (Y.getSpouse() != address(X)) {
    //                 return false;
    //             }
    //         }
    //     }
    //     return true;
    // }

    // // Invariant: no self marriage
    // function echidna_no_self_marriage() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         if (X.getSpouse() == address(X)) {
    //             // Self-marriage detected -> fail property
    //             return false;
    //         }
    //     }
    //     return true;
    // }

    // // Invariant: if X has a spouse, that spouse must be a Taxpayer contract
    // function echidna_spouse_is_taxpayer_contract() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         address s = X.getSpouse();
    //         if (s != address(0)) {
    //             // Cast and verify it behaves like a Taxpayer contract
    //             // If s is not a contract implementing isContract(), this will likely return false
    //             bool ok = Taxpayer(s).isContract();
    //             if (!ok) {
    //                 return false;
    //             }
    //         }
    //     }
    //     return true;
    // }

    // // Invariant: underage marriage forbidden (both endpoints must be >= 18 if married)
    // function echidna_underage_marriage_forbidden() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         address s = X.exposedSpouse();
    //         if (s != address(0)) {
    //             ExposedTaxpayer Y = ExposedTaxpayer(s);
    //             // If married, both X and Y must be at least 18
    //             if (X.exposedAge() < 18 || Y.exposedAge() < 18) {
    //                 return false;
    //             }
    //         }
    //     }
    //     return true;
    // }

    // // Invariant: spouse must be one of the tracked taxpayers (or zero)
    // function echidna_spouse_in_pool() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         address s = X.exposedSpouse();
    //         if (s != address(0)) {
    //             bool found = false;
    //             for (uint256 j = 0; j < people.length; j++) {
    //                 if (address(people[j]) == s) {
    //                     found = true;
    //                     break;
    //                 }
    //             }
    //             if (!found) return false;
    //         }
    //     }
    //     return true;
    // }

    // // Invariant: consistency between isMarried flag and spouse reference
    // function echidna_marriage_consistency() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer X = people[i];
    //         address s = X.exposedSpouse();
    //         bool m = X.exposedIsMarried();
    //         // If not married, spouse must be zero; if spouse is nonzero, married must be true
    //         if (!m && s != address(0)) return false;
    //         if (s == address(0) && m) return false;
    //     }
    //     return true;
    // }

    // // Invariant: monogamy — no taxpayer is the spouse of more than one person
    // function echidna_monogamy() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         // Count how many taxpayers reference this person as spouse
    //         uint256 refs = 0;
    //         for (uint256 j = 0; j < people.length; j++) {
    //             if (people[j].exposedSpouse() == address(people[i])) {
    //                 refs++;
    //                 if (refs > 1) {
    //                     return false;
    //                 }
    //             }
    //         }
    //     }
    //     return true;
    // }
    
    // Invariant: married couple's total allowance capped with age-aware defaults
    // 
    // function echidna_check_allowance_single() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer A = people[i];
    //         if (A.exposedSpouse() == address(0)) {
    //             // uint256 expected = (A.exposedAge() >= 65) ? 7000 : 5000;
    //             uint256 expected = 5000;
    //             if (A.getTaxAllowance() != expected) return false;
    //         }
    //     }
    //     return true;
    // }

    // function base(ExposedTaxpayer X) internal view returns (uint256) {
    //     return X.defaultAllowance();
    // }
    
    // function echidna_pool_sum_conserved() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer A = people[i];
    //         address s = A.exposedSpouse();
    //         if (s == address(0)) continue;
    
    //         ExposedTaxpayer B = ExposedTaxpayer(s);
    //         // only check once per couple
    //         if (address(A) > address(B)) continue;
    
    //         uint256 sum = A.getTaxAllowance() + B.getTaxAllowance();
    //         uint256 expected = base(A) + base(B);
    //         if (sum != expected) return false;
    //     }
    //     return true;
    // }
    
    // Invariant: incest forbidden
    // A taxpayer cannot marry:
    // - their parent
    // - their child
    // - their sibling (shared parent)
    // function echidna_no_incest() public view returns (bool) {
    //     for (uint256 i = 0; i < people.length; i++) {
    //         ExposedTaxpayer A = people[i];
    //         address s = A.exposedSpouse();
    //         if (s == address(0)) continue;
    
    //         ExposedTaxpayer B = ExposedTaxpayer(s);
    //         // 1. Parent-child (A married to parent)
    //         if (s == A.exposedParent1() || s == A.exposedParent2()) {
    //             return false;
    //         }
    //         // 2. Parent-child (A married to child)
    //         if (
    //             A == ExposedTaxpayer(B.exposedParent1()) ||
    //             A == ExposedTaxpayer(B.exposedParent2())
    //         ) {
    //             return false;
    //         }
    //         // 3. Siblings (share at least one parent)
    //         address A_p1 = A.exposedParent1();
    //         address A_p2 = A.exposedParent2();
    //         address B_p1 = B.exposedParent1();
    //         address B_p2 = B.exposedParent2();
    //         if (
    //             (A_p1 != address(0) && (A_p1 == B_p1 || A_p1 == B_p2)) ||
    //             (A_p2 != address(0) && (A_p2 == B_p1 || A_p2 == B_p2))
    //         ) {
    //             return false;
    //         }
    //     }
    //     return true;
    // }


    function base(ExposedTaxpayer X) internal view returns (uint256) {
        return X.exposedAge() >= 65 ? 7000 : 5000;
    }
    
    // 3.A: If single, allowance must equal the age-based default.
    function echidna_single_allowance_is_age_default() public view returns (bool) {
        for (uint256 i = 0; i < people.length; i++) {
            ExposedTaxpayer A = people[i];
            if (A.exposedSpouse() == address(0)) {
                uint256 expected = base(A);
                if (A.getTaxAllowance() != expected) return false;
            }
        }
        return true;
    }
    
    // 3.B: If married, the pooled allowance must equal the sum of both age-based defaults.
    function echidna_married_pool_sum_is_age_default_sum() public view returns (bool) {
        for (uint256 i = 0; i < people.length; i++) {
            ExposedTaxpayer A = people[i];
            address s = A.exposedSpouse();
            if (s == address(0)) continue;
    
            ExposedTaxpayer B = ExposedTaxpayer(s);
    
            // only check once per couple
            if (address(A) > address(B)) continue;
    
            uint256 expected = base(A) + base(B);
            uint256 sum = A.getTaxAllowance() + B.getTaxAllowance();
            if (sum != expected) return false;
        }
        return true;
    }
}

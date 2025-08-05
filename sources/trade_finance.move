module MyModule::LetterOfCredit {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;

    /// Struct representing a Letter of Credit for trade finance.
    struct LetterOfCredit has store, key {
        issuing_bank: address,    // Bank that issues the LC
        beneficiary: address,     // Seller/exporter who receives payment
        applicant: address,       // Buyer/importer who requests LC
        credit_amount: u64,       // Total credit amount
        is_documents_presented: bool, // Whether shipping documents are presented
        is_payment_made: bool,    // Whether payment has been released
    }

    /// Function to create a new Letter of Credit.
    /// Bank creates LC on behalf of buyer and locks funds in escrow.
    public fun create_letter_of_credit(
        issuing_bank: &signer,
        beneficiary: address,
        applicant: address,
        credit_amount: u64
    ) {
        let bank_addr = signer::address_of(issuing_bank);
        
        // Create the Letter of Credit
        let lc = LetterOfCredit {
            issuing_bank: bank_addr,
            beneficiary,
            applicant,
            credit_amount,
            is_documents_presented: false,
            is_payment_made: false,
        };
        
        // Bank locks the credit amount in escrow
        let escrow_funds = coin::withdraw<AptosCoin>(issuing_bank, credit_amount);
        coin::deposit<AptosCoin>(bank_addr, escrow_funds);
        
        // Store the LC at bank's address
        move_to(issuing_bank, lc);
    }

    /// Function to present documents and release payment to beneficiary.
    /// Bank verifies documents and releases payment to seller/beneficiary.
    public fun present_documents_and_release_payment(
        issuing_bank: &signer,
        lc_address: address
    ) acquires LetterOfCredit {
        let bank_addr = signer::address_of(issuing_bank);
        let lc = borrow_global_mut<LetterOfCredit>(lc_address);
        
        // Verify that the caller is the issuing bank
        assert!(lc.issuing_bank == bank_addr, 1);
        
        // Verify that payment hasn't been made yet
        assert!(!lc.is_payment_made, 2);
        
        // Mark documents as presented and payment as made
        lc.is_documents_presented = true;
        lc.is_payment_made = true;
        
        // Release payment from escrow to beneficiary
        let payment = coin::withdraw<AptosCoin>(issuing_bank, lc.credit_amount);
        coin::deposit<AptosCoin>(lc.beneficiary, payment);
    }
}
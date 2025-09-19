;; Digital Fashion NFT Smart Contract
;; A comprehensive NFT contract for digital fashion items with advanced features

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-NOT-OWNER (err u403))
(define-constant ERR-TRANSFER-FAILED (err u500))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-MARKETPLACE-NOT-ENABLED (err u405))
(define-constant ERR-ITEM-NOT-FOR-SALE (err u406))
(define-constant ERR-INVALID-PRICE (err u407))
(define-constant ERR-ROYALTY-TOO-HIGH (err u408))
(define-constant ERR-INVALID-PRINCIPAL (err u409))
(define-constant ERR-EMPTY-STRING (err u410))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Fashion categories
(define-constant CATEGORY-CLOTHING u1)
(define-constant CATEGORY-ACCESSORIES u2)
(define-constant CATEGORY-FOOTWEAR u3)
(define-constant CATEGORY-JEWELRY u4)
(define-constant CATEGORY-BAGS u5)

;; Rarity levels
(define-constant RARITY-COMMON u1)
(define-constant RARITY-UNCOMMON u2)
(define-constant RARITY-RARE u3)
(define-constant RARITY-EPIC u4)
(define-constant RARITY-LEGENDARY u5)

;; Data variables
(define-data-var next-token-id uint u1)
(define-data-var contract-uri (string-ascii 256) "")
(define-data-var marketplace-enabled bool true)
(define-data-var base-royalty-percentage uint u250) ;; 2.5%
(define-data-var max-royalty-percentage uint u1000) ;; 10%

;; NFT trait definition
(define-non-fungible-token digital-fashion uint)

;; Fashion item metadata
(define-map fashion-items
  { token-id: uint }
  {
    name: (string-utf8 64),
    description: (string-utf8 256),
    image-uri: (string-ascii 256),
    category: uint,
    rarity: uint,
    designer: principal,
    creation-timestamp: uint,
    attributes: (string-utf8 512),
    edition-number: uint,
    max-editions: uint,
    is-limited-edition: bool
  }
)

;; Token ownership tracking
(define-map token-owners
  { token-id: uint }
  { owner: principal }
)

;; Marketplace listings
(define-map marketplace-listings
  { token-id: uint }
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    is-auction: bool,
    auction-end: uint,
    highest-bidder: (optional principal),
    highest-bid: uint
  }
)

;; Designer profiles
(define-map designer-profiles
  { designer: principal }
  {
    name: (string-utf8 64),
    bio: (string-utf8 256),
    verified: bool,
    royalty-percentage: uint,
    total-items-created: uint
  }
)

;; User collections
(define-map user-collections
  { owner: principal }
  { token-ids: (list 1000 uint) }
)

;; Approval mappings
(define-map token-approvals
  { token-id: uint }
  { approved: principal }
)

(define-map operator-approvals
  { owner: principal, operator: principal }
  { approved: bool }
)

;; Fashion trends tracking
(define-map trend-categories
  { category: uint, month: uint, year: uint }
  { popularity-score: uint, item-count: uint }
)

;; Revenue tracking
(define-map revenue-tracking
  { designer: principal }
  { total-sales: uint, total-royalties: uint }
)

;; Helper functions

;; Get next token ID and increment
(define-private (get-next-token-id)
  (let ((token-id (var-get next-token-id)))
    (var-set next-token-id (+ token-id u1))
    token-id
  )
)

;; Validate category
(define-private (is-valid-category (category uint))
  (and (>= category CATEGORY-CLOTHING)
       (<= category CATEGORY-BAGS))
)

;; Validate rarity
(define-private (is-valid-rarity (rarity uint))
  (and (>= rarity RARITY-COMMON)
       (<= rarity RARITY-LEGENDARY))
)

;; Validate royalty percentage
(define-private (is-valid-royalty (percentage uint))
  (<= percentage (var-get max-royalty-percentage))
)

;; Validate string is not empty
(define-private (is-valid-string-utf8 (str (string-utf8 512)))
  (> (len str) u0)
)

;; Validate ASCII string is not empty
(define-private (is-valid-string-ascii (str (string-ascii 256)))
  (> (len str) u0)
)

;; Validate principal is not zero address
(define-private (is-valid-principal (principal-to-check principal))
  (not (is-eq principal-to-check 'ST000000000000000000002AMW42H))
)

;; Validate token ID exists
(define-private (token-exists (token-id uint))
  (is-some (map-get? fashion-items { token-id: token-id }))
)

;; Validate auction duration
(define-private (is-valid-auction-duration (duration uint))
  (and (>= duration u1) (<= duration u52560)) ;; 1 block to ~1 year
)

;; Calculate current timestamp (block height as proxy)
(define-private (get-current-timestamp)
  stacks-block-height
)

;; Check if sender is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Public functions

;; Initialize or register a designer
(define-public (register-designer 
  (name (string-utf8 64))
  (bio (string-utf8 256))
  (royalty-percentage uint))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-string-utf8 name) ERR-EMPTY-STRING)
    (asserts! (is-valid-string-utf8 bio) ERR-EMPTY-STRING)
    (asserts! (is-valid-royalty royalty-percentage) ERR-INVALID-INPUT)
    
    (map-set designer-profiles
      { designer: tx-sender }
      {
        name: name,
        bio: bio,
        verified: false,
        royalty-percentage: royalty-percentage,
        total-items-created: u0
      }
    )
    (ok true)
  )
)

;; Mint a new digital fashion item
(define-public (mint-fashion-item
  (recipient principal)
  (name (string-utf8 64))
  (description (string-utf8 256))
  (image-uri (string-ascii 256))
  (category uint)
  (rarity uint)
  (attributes (string-utf8 512))
  (max-editions uint)
  (is-limited-edition bool))
  (let (
    (token-id (get-next-token-id))
    (current-time (get-current-timestamp))
  )
    ;; Validate inputs
    (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-string-utf8 name) ERR-EMPTY-STRING)
    (asserts! (is-valid-string-utf8 description) ERR-EMPTY-STRING)
    (asserts! (is-valid-string-ascii image-uri) ERR-EMPTY-STRING)
    (asserts! (is-valid-string-utf8 attributes) ERR-EMPTY-STRING)
    (asserts! (is-valid-category category) ERR-INVALID-INPUT)
    (asserts! (is-valid-rarity rarity) ERR-INVALID-INPUT)
    (asserts! (> max-editions u0) ERR-INVALID-INPUT)
    
    ;; Mint the NFT
    (try! (nft-mint? digital-fashion token-id recipient))
    
    ;; Store metadata
    (map-set fashion-items
      { token-id: token-id }
      {
        name: name,
        description: description,
        image-uri: image-uri,
        category: category,
        rarity: rarity,
        designer: tx-sender,
        creation-timestamp: current-time,
        attributes: attributes,
        edition-number: u1,
        max-editions: max-editions,
        is-limited-edition: is-limited-edition
      }
    )
    
    ;; Update token owner tracking
    (map-set token-owners
      { token-id: token-id }
      { owner: recipient }
    )
    
    ;; Update user collection
    (let ((current-collection (default-to (list) (get token-ids (map-get? user-collections { owner: recipient })))))
      (map-set user-collections
        { owner: recipient }
        { token-ids: (unwrap! (as-max-len? (append current-collection token-id) u1000) ERR-TRANSFER-FAILED) }
      )
    )
    
    ;; Update designer stats
    (match (map-get? designer-profiles { designer: tx-sender })
      profile (map-set designer-profiles
        { designer: tx-sender }
        (merge profile { total-items-created: (+ (get total-items-created profile) u1) })
      )
      (map-set designer-profiles
        { designer: tx-sender }
        {
          name: u"",
          bio: u"",
          verified: false,
          royalty-percentage: (var-get base-royalty-percentage),
          total-items-created: u1
        }
      )
    )
    
    ;; Update trend tracking
    (let (
      (current-month (mod current-time u30))
      (current-year (/ current-time u365))
    )
      (match (map-get? trend-categories { category: category, month: current-month, year: current-year })
        trend-data (map-set trend-categories
          { category: category, month: current-month, year: current-year }
          {
            popularity-score: (+ (get popularity-score trend-data) rarity),
            item-count: (+ (get item-count trend-data) u1)
          }
        )
        (map-set trend-categories
          { category: category, month: current-month, year: current-year }
          {
            popularity-score: rarity,
            item-count: u1
          }
        )
      )
    )
    
    (ok token-id)
  )
)

;; Transfer function
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    ;; Validate inputs
    (asserts! (token-exists token-id) ERR-NOT-FOUND)
    (asserts! (is-valid-principal sender) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    
    (try! (nft-transfer? digital-fashion token-id sender recipient))
    (map-set token-owners { token-id: token-id } { owner: recipient })
    (map-delete marketplace-listings { token-id: token-id })
    (map-delete token-approvals { token-id: token-id })
    (ok true)
  )
)

;; List item on marketplace
(define-public (list-on-marketplace 
  (token-id uint)
  (price uint)
  (is-auction bool)
  (auction-duration uint))
  (let ((owner (unwrap! (nft-get-owner? digital-fashion token-id) ERR-NOT-FOUND)))
    ;; Validate inputs
    (asserts! (token-exists token-id) ERR-NOT-FOUND)
    (asserts! (> price u0) ERR-INVALID-PRICE)
    (asserts! (is-valid-auction-duration auction-duration) ERR-INVALID-INPUT)
    (asserts! (var-get marketplace-enabled) ERR-MARKETPLACE-NOT-ENABLED)
    (asserts! (is-eq tx-sender owner) ERR-NOT-OWNER)
    
    (map-set marketplace-listings
      { token-id: token-id }
      {
        seller: tx-sender,
        price: price,
        listed-at: (get-current-timestamp),
        is-auction: is-auction,
        auction-end: (+ (get-current-timestamp) auction-duration),
        highest-bidder: none,
        highest-bid: u0
      }
    )
    (ok true)
  )
)

;; Purchase item from marketplace
(define-public (purchase-from-marketplace (token-id uint))
  (let (
    (listing (unwrap! (map-get? marketplace-listings { token-id: token-id }) ERR-ITEM-NOT-FOR-SALE))
    (seller (get seller listing))
    (price (get price listing))
    (item-data (unwrap! (map-get? fashion-items { token-id: token-id }) ERR-NOT-FOUND))
    (designer (get designer item-data))
    (designer-profile (map-get? designer-profiles { designer: designer }))
    (royalty-percentage (match designer-profile
      profile (get royalty-percentage profile)
      (var-get base-royalty-percentage)))
    (royalty-amount (/ (* price royalty-percentage) u10000))
    (seller-amount (- price royalty-amount))
  )
    (begin
      ;; Validate inputs
      (asserts! (token-exists token-id) ERR-NOT-FOUND)
      (asserts! (not (get is-auction listing)) ERR-INVALID-INPUT)
      (asserts! (>= (stx-get-balance tx-sender) price) ERR-INSUFFICIENT-FUNDS)
      
      ;; Transfer payment to seller
      (try! (stx-transfer? seller-amount tx-sender seller))
      
      ;; Transfer royalty to designer (if different from seller)
      (if (not (is-eq designer seller))
        (try! (stx-transfer? royalty-amount tx-sender designer))
        true
      )
      
      ;; Transfer NFT
      (try! (nft-transfer? digital-fashion token-id seller tx-sender))
      
      ;; Update token owner tracking
      (map-set token-owners { token-id: token-id } { owner: tx-sender })
      
      ;; Update revenue tracking
      (match (map-get? revenue-tracking { designer: designer })
        revenue-data (map-set revenue-tracking
          { designer: designer }
          {
            total-sales: (+ (get total-sales revenue-data) price),
            total-royalties: (+ (get total-royalties revenue-data) royalty-amount)
          }
        )
        (map-set revenue-tracking
          { designer: designer }
          {
            total-sales: price,
            total-royalties: royalty-amount
          }
        )
      )
      
      ;; Remove from marketplace
      (map-delete marketplace-listings { token-id: token-id })
      
      (ok true)
    )
  )
)

;; Remove listing from marketplace
(define-public (remove-from-marketplace (token-id uint))
  (let ((listing (unwrap! (map-get? marketplace-listings { token-id: token-id }) ERR-ITEM-NOT-FOR-SALE)))
    ;; Validate inputs
    (asserts! (token-exists token-id) ERR-NOT-FOUND)
    (asserts! (is-eq tx-sender (get seller listing)) ERR-NOT-OWNER)
    
    (map-delete marketplace-listings { token-id: token-id })
    (ok true)
  )
)

;; Approve token transfer
(define-public (approve (token-id uint) (spender principal))
  (let ((owner (unwrap! (nft-get-owner? digital-fashion token-id) ERR-NOT-FOUND)))
    ;; Validate inputs
    (asserts! (token-exists token-id) ERR-NOT-FOUND)
    (asserts! (is-valid-principal spender) ERR-INVALID-PRINCIPAL)
    (asserts! (is-eq tx-sender owner) ERR-NOT-OWNER)
    
    (map-set token-approvals
      { token-id: token-id }
      { approved: spender }
    )
    (ok true)
  )
)

;; Set approval for all tokens
(define-public (set-approval-for-all (operator principal) (approved bool))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-principal operator) ERR-INVALID-PRINCIPAL)
    
    (map-set operator-approvals
      { owner: tx-sender, operator: operator }
      { approved: approved }
    )
    (ok true)
  )
)

;; Verify designer (contract owner only)
(define-public (verify-designer (designer principal))
  (begin
    ;; Validate inputs
    (asserts! (is-valid-principal designer) ERR-INVALID-PRINCIPAL)
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (match (map-get? designer-profiles { designer: designer })
      profile (begin
        (map-set designer-profiles
          { designer: designer }
          (merge profile { verified: true })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Update marketplace status (contract owner only)
(define-public (set-marketplace-enabled (enabled bool))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set marketplace-enabled enabled)
    (ok true)
  )
)

;; Read-only functions

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
  (match (map-get? fashion-items { token-id: token-id })
    item-data (ok (some (get image-uri item-data)))
    (ok none)
  )
)

;; Get fashion item metadata
(define-read-only (get-fashion-item (token-id uint))
  (map-get? fashion-items { token-id: token-id })
)

;; Get owner of token
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? digital-fashion token-id))
)

;; Get user collection
(define-read-only (get-user-collection (owner principal))
  (get token-ids (map-get? user-collections { owner: owner }))
)

;; Get marketplace listing
(define-read-only (get-marketplace-listing (token-id uint))
  (map-get? marketplace-listings { token-id: token-id })
)

;; Get designer profile
(define-read-only (get-designer-profile (designer principal))
  (map-get? designer-profiles { designer: designer })
)

;; Get trend data
(define-read-only (get-trend-data (category uint) (month uint) (year uint))
  (map-get? trend-categories { category: category, month: month, year: year })
)

;; Get revenue data
(define-read-only (get-revenue-data (designer principal))
  (map-get? revenue-tracking { designer: designer })
)

;; Get approved address for token
(define-read-only (get-approved (token-id uint))
  (map-get? token-approvals { token-id: token-id })
)

;; Check if operator is approved for all tokens
(define-read-only (is-approved-for-all (owner principal) (operator principal))
  (default-to false (get approved (map-get? operator-approvals { owner: owner, operator: operator })))
)

;; Get contract info
(define-read-only (get-contract-info)
  {
    total-supply: (- (var-get next-token-id) u1),
    marketplace-enabled: (var-get marketplace-enabled),
    base-royalty: (var-get base-royalty-percentage),
    max-royalty: (var-get max-royalty-percentage),
    contract-owner: CONTRACT-OWNER
  }
)
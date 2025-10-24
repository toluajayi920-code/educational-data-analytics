(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))

(define-map data-sources
    uint
    {
        source-name: (string-ascii 100),
        integration-type: (string-ascii 50),
        connected-at: uint,
        last-sync: uint,
        active: bool
    }
)

(define-map predictive-models
    uint
    {
        model-name: (string-ascii 100),
        target-metric: (string-ascii 50),
        accuracy-rate: uint,
        training-data-size: uint,
        created-by: principal,
        status: (string-ascii 20)
    }
)

(define-map model-predictions
    { model-id: uint, prediction-id: uint }
    {
        entity-id: (string-ascii 50),
        predicted-value: uint,
        confidence-level: uint,
        prediction-date: uint,
        actual-value: uint
    }
)

(define-map recommendations
    uint
    {
        entity-type: (string-ascii 50),
        entity-id: (string-ascii 50),
        recommendation-text: (string-ascii 300),
        priority: (string-ascii 20),
        impact-score: uint,
        generated-at: uint,
        analyst: principal
    }
)

(define-data-var next-source-id uint u1)
(define-data-var next-model-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var next-recommendation-id uint u1)

(define-public (register-data-source 
    (source-name (string-ascii 100)) 
    (integration-type (string-ascii 50)))
    (let ((source-id (var-get next-source-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set data-sources source-id {
            source-name: source-name,
            integration-type: integration-type,
            connected-at: stacks-block-height,
            last-sync: stacks-block-height,
            active: true
        })
        (var-set next-source-id (+ source-id u1))
        (ok source-id)
    )
)

(define-public (create-predictive-model 
    (model-name (string-ascii 100)) 
    (target-metric (string-ascii 50)) 
    (accuracy-rate uint) 
    (training-data-size uint))
    (let ((model-id (var-get next-model-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set predictive-models model-id {
            model-name: model-name,
            target-metric: target-metric,
            accuracy-rate: accuracy-rate,
            training-data-size: training-data-size,
            created-by: tx-sender,
            status: "active"
        })
        (var-set next-model-id (+ model-id u1))
        (ok model-id)
    )
)

(define-public (store-prediction 
    (model-id uint) 
    (entity-id (string-ascii 50)) 
    (predicted-value uint) 
    (confidence-level uint))
    (let ((prediction-id (var-get next-prediction-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? predictive-models model-id)) err-not-found)
        (map-set model-predictions { model-id: model-id, prediction-id: prediction-id } {
            entity-id: entity-id,
            predicted-value: predicted-value,
            confidence-level: confidence-level,
            prediction-date: stacks-block-height,
            actual-value: u0
        })
        (var-set next-prediction-id (+ prediction-id u1))
        (ok prediction-id)
    )
)

(define-public (update-actual-value (model-id uint) (prediction-id uint) (actual-value uint))
    (let ((prediction (unwrap! (map-get? model-predictions { model-id: model-id, prediction-id: prediction-id }) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set model-predictions { model-id: model-id, prediction-id: prediction-id } 
            (merge prediction { actual-value: actual-value }))
        (ok true)
    )
)

(define-public (generate-recommendation 
    (entity-type (string-ascii 50)) 
    (entity-id (string-ascii 50)) 
    (recommendation-text (string-ascii 300)) 
    (priority (string-ascii 20)) 
    (impact-score uint))
    (let ((rec-id (var-get next-recommendation-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set recommendations rec-id {
            entity-type: entity-type,
            entity-id: entity-id,
            recommendation-text: recommendation-text,
            priority: priority,
            impact-score: impact-score,
            generated-at: stacks-block-height,
            analyst: tx-sender
        })
        (var-set next-recommendation-id (+ rec-id u1))
        (ok rec-id)
    )
)

(define-read-only (get-data-source (source-id uint))
    (map-get? data-sources source-id)
)

(define-read-only (get-predictive-model (model-id uint))
    (map-get? predictive-models model-id)
)

(define-read-only (get-prediction (model-id uint) (prediction-id uint))
    (map-get? model-predictions { model-id: model-id, prediction-id: prediction-id })
)

(define-read-only (get-recommendation (rec-id uint))
    (map-get? recommendations rec-id)
)


# Deep Dive: Circuit Breaker Pattern

> Part of the [Solution Architect Study Guide](../README.md). Background: [chapter 03, resilience patterns](../03-Architecture-Styles-and-Patterns.md#52-resilience-patterns) and [chapter 10, designing for failure](../10-Reliability-Observability-Performance.md#2-designing-for-failure).

The **circuit breaker pattern** is a design pattern used in distributed systems and microservices to handle failures gracefully. It stops a service from repeatedly calling an operation that is likely to fail. This saves resources, prevents cascading failures and gives the failing dependency time to recover.

The name comes from electrical circuit breakers: when there is a fault, the breaker "trips" and cuts the circuit until it is safe to close it again.

---

## 1. States

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Closed
    Closed --> Open: Failure threshold reached
    Open --> HalfOpen: Break duration elapsed
    HalfOpen --> Closed: Trial calls succeed
    HalfOpen --> Open: A trial call fails
```

1. **Closed**
   - Requests flow normally to the dependency.
   - The breaker records successes and failures (count or rate, over a sliding window).
2. **Open**
   - When failures exceed the threshold, the breaker opens.
   - Calls fail immediately (or go to a fallback) without reaching the dependency.
   - This removes load from the failing dependency and frees the caller's threads and connections.
3. **Half-open**
   - After a cool-down period, the breaker lets a limited number of trial requests through.
   - If they succeed, it closes again; if any fails, it opens again.

---

## 2. How it works

1. **Normal operation (closed):** requests flow; the breaker tracks the failure rate.
2. **Failure detected (open):** the threshold is reached, the breaker opens, calls fail fast.
3. **Recovery check (half-open):** after the timeout, a few trial calls test the dependency.
4. **Recovered (closed)** or **still failing (open)** depending on the trial results.

---

## 3. Benefits

1. **Failure isolation:** a failing dependency cannot drag down the whole system (no cascading failures).
2. **Resource conservation:** no threads, connections or time wasted on calls that will fail.
3. **Faster recovery:** the dependency gets breathing room instead of a flood of retries.
4. **Better user experience:** fast, clear failures or fallbacks instead of long timeouts.

---

## 4. When to use it

- **Microservices:** synchronous calls between services, especially over unreliable networks.
- **Distributed systems:** to contain partial failures.
- **Third-party integrations:** payment gateways, insurer or bank APIs, SaaS services.
- **Shared infrastructure:** calls to databases, caches or search clusters that can become overloaded.

**Not needed for:** in-process calls, or asynchronous work through queues (where retries, dead-letter queues and back-pressure do the job).

---

## 5. Design guidance

| Setting | Guidance |
| --- | --- |
| Failure definition | Count timeouts, connection errors and 5xx responses; do **not** count 4xx client errors (they are not dependency failures) |
| Threshold | Use a failure **rate** over a sliding window with a minimum number of calls (for example 50% of at least 20 calls in 30 seconds), not a raw count |
| Break duration | Long enough for recovery (for example 15 to 60 seconds); consider increasing it if the breaker keeps re-opening |
| Half-open trials | Allow only a few calls, so a recovering dependency is not flooded |
| Scope | One breaker per dependency (or per endpoint), never one global breaker |
| Fallback | Cached data, default values, degraded feature, queued request, or a clear error message |
| Combine with | Timeouts (always), retries with backoff and jitter (inside the breaker, few attempts), bulkheads, rate limiting |
| Observability | Emit metrics and logs on every state change; alert when a breaker stays open |

**Order of resilience policies** (outermost to innermost) commonly used: fallback → retry → circuit breaker → timeout → call. Put retries **outside** the breaker so that an open breaker stops retries immediately.

---

## 6. Implementations

### 6.1 Java with Spring Boot and Resilience4j

```java
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ExampleController {

    private static final String SERVICE_NAME = "exampleService";

    @GetMapping("/example")
    @CircuitBreaker(name = SERVICE_NAME, fallbackMethod = "fallbackResponse")
    public String getExample() {
        // Simulate a call to a remote service
        if (Math.random() > 0.5) {
            throw new RuntimeException("Simulated service failure");
        }
        return "Service call succeeded!";
    }

    public String fallbackResponse(Throwable t) {
        return "Service is temporarily unavailable. Please try again later.";
    }
}
```

```yaml
# application.yml
resilience4j.circuitbreaker:
  instances:
    exampleService:
      slidingWindowType: COUNT_BASED
      slidingWindowSize: 20
      minimumNumberOfCalls: 10
      failureRateThreshold: 50
      waitDurationInOpenState: 30s
      permittedNumberOfCallsInHalfOpenState: 3
```

### 6.2 Node.js with opossum

```javascript
const CircuitBreaker = require('opossum');

const riskyServiceCall = () =>
  new Promise((resolve, reject) => {
    if (Math.random() > 0.5) reject(new Error('Simulated failure'));
    else resolve('Service call succeeded!');
  });

const breaker = new CircuitBreaker(riskyServiceCall, {
  timeout: 5000,                 // ms to wait for the call
  errorThresholdPercentage: 50,  // % of failures that opens the circuit
  resetTimeout: 10000,           // ms before trying again (half-open)
});

breaker.fallback(() => 'Service is temporarily unavailable.');
breaker.on('open', () => console.warn('Circuit opened'));

breaker.fire().then(console.log).catch(console.error);
```

### 6.3 .NET with Microsoft.Extensions.Http.Resilience (Polly v8)

```csharp
builder.Services.AddHttpClient<PaymentClient>(c => c.BaseAddress = new Uri("https://payments.example.com"))
    .AddResilienceHandler("payments", pipeline =>
    {
        pipeline.AddRetry(new HttpRetryStrategyOptions
        {
            MaxRetryAttempts = 2,
            BackoffType = DelayBackoffType.Exponential,
            UseJitter = true
        });
        pipeline.AddCircuitBreaker(new HttpCircuitBreakerStrategyOptions
        {
            FailureRatio = 0.5,
            MinimumThroughput = 20,
            SamplingDuration = TimeSpan.FromSeconds(30),
            BreakDuration = TimeSpan.FromSeconds(30)
        });
        pipeline.AddTimeout(TimeSpan.FromSeconds(5));
    });
```

For most cases `AddStandardResilienceHandler()` gives sensible defaults (rate limiter, total timeout, retry, circuit breaker, attempt timeout).

### 6.4 Platform level

A **service mesh** (Istio outlier detection, Linkerd, Envoy) or an **API gateway** can apply circuit breaking without code changes. Code-level breakers allow richer fallbacks; platform-level breakers give consistency across languages.

---

## 7. Real-world use

1. **Netflix** popularised the pattern with **Hystrix**. Hystrix has been in maintenance mode since 2018; Netflix recommends **Resilience4j** and adaptive approaches instead.
2. **E-commerce:** protect checkout from a slow payment or recommendation service; show the page without recommendations rather than failing.
3. **APIs:** protect an API from cascading failures when a third-party provider is down.
4. **Banking and insurance:** wrap calls to bank, card scheme and insurer APIs; queue requests for later when the breaker is open.

---

## 8. Common mistakes

| Mistake | Effect | Fix |
| --- | --- | --- |
| No timeout under the breaker | Calls hang; the breaker never sees failures quickly | Always set a timeout |
| Counting client errors (4xx) | Breaker opens because of bad requests | Count only dependency failures |
| One breaker for many dependencies | One failure blocks everything | One breaker per dependency |
| Aggressive retries without a breaker | Retry storm makes the outage worse | Few retries with backoff and jitter, plus a breaker |
| No monitoring of breaker state | Silent degradation | Metrics, logs and alerts on state changes |

---

## 9. Self-check

1. Explain the three states and the transitions between them.
2. Why should 4xx responses usually not count as failures?
3. Where should retries sit relative to the circuit breaker, and why?
4. What fallback would you use for a product recommendation service? For a payment service?

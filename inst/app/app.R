# Teaching app: response to a single training session (DECISIONS.md, D-031).
# Every number comes from trainingmodels::session_response(); the app only
# passes the inputs and draws what it returns. Runs locally with run_app()
# and in the browser with Shinylive (A-013).

library(shiny)
library(trainingmodels)

article_url <- "https://jorgedelro.github.io/trainingmodels/articles/banister-model.html"

ui <- fluidPage(
  title = "Response to a single session",
  h2("Response to a single session"),
  sidebarLayout(
    sidebarPanel(
      radioButtons("model", "Model",
                   c("Two-component" = "two_component",
                     "Fitness-only" = "fitness_only")),
      sliderInput("k1", "k1 (fitness gain)", min = 0, max = 5, value = 1,
                  step = 0.05),
      sliderInput("tau1", "tau1 (fitness time constant, days)", min = 1,
                  max = 100, value = 45, step = 1),
      conditionalPanel(
        "input.model == 'two_component'",
        sliderInput("k2", "k2 (fatigue gain)", min = 0, max = 5, value = 2,
                    step = 0.05),
        sliderInput("tau2", "tau2 (fatigue time constant, days)", min = 1,
                    max = 100, value = 15, step = 1)
      ),
      sliderInput("days", "Days shown", min = 10, max = 365, value = 100,
                  step = 1),
      radioButtons("same_day_load", "Timing convention",
                   c("Exclude: a day's load counts from the next day" = "exclude",
                     "Include: a day's load counts the same day" = "include"))
    ),
    mainPanel(
      p("The curve is the effect on predicted performance of one unit of",
        "load, on each day after a single training session. With the default",
        "parameters (Morton et al. 1990) the session first lowers performance",
        "and later raises it. In Busso & Chalencon (2023), alternative",
        "parameter sets with a similar fit gave small, although statistically",
        "significant, differences in the response to a session; the authors",
        "recommend characterising an athlete by that response, and by the",
        "times below, rather than by each parameter taken individually."),
      plotOutput("curve", height = "380px"),
      verbatimTextOutput("summary")
    )
  ),
  hr(),
  p(class = "text-muted",
    sprintf("trainingmodels %s.", utils::packageVersion("trainingmodels")),
    "Theory, formulas and limitations:",
    a("The Banister model", href = article_url, target = "_blank"), ".")
)

server <- function(input, output, session) {
  response <- reactive({
    two <- input$model == "two_component"
    session_response(
      k1 = input$k1, tau1 = input$tau1,
      k2 = if (two) input$k2, tau2 = if (two) input$tau2,
      model = input$model, days = input$days,
      same_day_load = input$same_day_load
    )
  })

  output$curve <- renderPlot({
    r <- response()
    op <- par(mar = c(4, 4, 1, 1), las = 1, bty = "n", col.axis = "grey30",
              col.lab = "grey30", fg = "grey60")
    on.exit(par(op))
    plot(r$curve$day, r$curve$effect, type = "n",
         ylim = range(r$curve$effect, 0),
         xlab = "Days after the session", ylab = "Effect per unit of load")
    abline(h = 0, col = "grey80")
    lines(r$curve$day, r$curve$effect, col = "#2a78d6", lwd = 2)
    # A time is marked when it exists and falls within the days shown.
    shown <- function(t) !is.na(t) && t <= r$days
    if (shown(r$time_to_recover)) {
      points(r$time_to_recover, 0, pch = 21, bg = "#2a78d6", col = "white",
             cex = 1.4)
      text(r$time_to_recover, 0, "time_to_recover", pos = 4, col = "grey20")
    }
    if (shown(r$time_to_peak)) {
      points(r$time_to_peak, r$peak_effect, pch = 21, bg = "#2a78d6",
             col = "white", cex = 1.4)
      text(r$time_to_peak, r$peak_effect, "time_to_peak", pos = 3,
           col = "grey20", xpd = NA)
    }
  })

  output$summary <- renderPrint(print(response()))
}

shinyApp(ui, server)

import kotlinx.coroutines.*

fun main() = runBlocking {
    delay(2000L)
    println("Delayed with coroutines!!! (PS kotlin cant do this at all without this crazy intervention!)")
}
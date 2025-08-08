module ServoCtrl (
    input       			clk_in, // Pin 4
    input       			rst_in, // Pin 88
    output  			d_out,      // PIN 73 motor derecho trasero base
	output  			d_out2,     // PIN 74   motor derecho trasero patita
    output  			d_out3,     // PIN 75 motor derecho delantero base
    output  			d_out4,     // PIN 85   motor derecho delantero patita
    output  			d_out5,     // PIN 77  izquierdo delantero base 
    output  			d_out6,     // PIN 15   izquierdo delantero patita
    output  			d_out7,     // PIN 16   izquierdo trasero base
    output  			d_out8      // PIN 27   izquierdo trasero patita
);
    // Registros y flip-flop de divisor de frecuencia
    reg [4:0]	freq_div;
    reg         div_out;
    // Registros para cargar valor de ciclo de trabajo de PWM
	reg [15:0]	duty_reg;
	reg [15:0]	duty_reg2;
    reg [15:0]	duty_reg3;
    reg [15:0]	duty_reg4;
    reg [15:0]	duty_reg5;
    reg [15:0]	duty_reg6;
    reg [15:0]	duty_reg7;
    reg [15:0]	duty_reg8;
    // Bit indicador de incremento o decremento de valor
	reg		    duty_flag;
	reg		    duty_flag2;
    reg		    duty_flag3;
    reg		    duty_flag4;
    reg		    duty_flag5;
    reg		    duty_flag6;
    reg		    duty_flag7;
    reg		    duty_flag8;
    // Registro y flip-flop de contador para incremento automatico
	reg [19:0]	delay_reg;
	reg		    delay_out;
	 
	 
	 /*
	 Etapa de división de frecuencia 27 Mhz a 1MHz:
    El oscilador es de 27MHz.
    Cada uno de los pulsos del oscilador se cuentan
    la bandera del contador indica el periodo de la señal
    después de 13 pulsos, el valor de la salida cambia y el contador se reinicia
    por lo que es un pulso de periodo simétrico (mismo tiempo en alto y en bajo)
	 */
    always @(posedge clk_in, posedge rst_in)
    begin
        if (rst_in)
		  begin
            freq_div <= 5'b00000;
				div_out <= 1'b0;
		  end
        else
        begin
            if (freq_div == 13)
				begin
                div_out <= ~div_out;
					 freq_div <= 5'b00000;
				end
				else
					freq_div <= freq_div + 1'b1;    
        end
    end
	 
    /* Etapa de retardo para incremetnto de valor en duty cycle
    A partir del generador de 1 MHz, se cuenta un retardo de
    800 us, por lo que al pasar este retardo, el valor de la bandera del contador cambia
    y el contador se reinicia
    */

    // Definición del valor de retardo, el retardo permite aumentar o disminuir la velocidad de cambio del duty cycle
    parameter retardo = 1000; // Si es más chico aumenta, si es mas grande disminuye, considerar el avance del servo
	 always @(posedge div_out, posedge rst_in)
    begin
        if (rst_in)
		  begin
            delay_reg <= 20'b00000000000000000000;
				delay_out <= 1'b0;
		  end
        else
        begin
            if (delay_reg == retardo) 
				begin
                delay_reg <= 20'b00000000000000000000;
					 delay_out <= ~delay_out;
				end
				else
					delay_reg <= delay_reg + 1'b1;    
        end
    end
	 
	 /* Instanciar modulos PWM, uno por cada servo */
	 
	 PWM PWM1(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in    (duty_reg),
		.wr_in		(1'b1),
		.d_out		(d_out)
	 );
	 
	 PWM PWM2(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg2),
		.wr_in		(1'b1),
		.d_out		(d_out2)
	 );

    PWM PWM3(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg3),
		.wr_in		(1'b1),
		.d_out		(d_out3)
	 );

    PWM PWM4(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg4),
		.wr_in		(1'b1),
		.d_out		(d_out4)
	 );

    PWM PWM5(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg5),
		.wr_in		(1'b1),
		.d_out		(d_out5)
	 );
     
     PWM PWM6(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg6),
		.wr_in		(1'b1),
		.d_out		(d_out6)
	 );
     
    PWM PWM7(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg7),
		.wr_in		(1'b1),
		.d_out		(d_out7)
	 );
    
    PWM PWM8(
		.div_in		(div_out),
		.rst_in		(rst_in),
		.clk_in		(clk_in),
		.duty_in	(duty_reg8),
		.wr_in		(1'b1),
		.d_out		(d_out8)
	 );


    /* Etapa de autómata
    A partir de definir una máquina de estados, se logra el control de los servos
    Cada estados es un par de servos a mover, dependiendo el estado es el par de servos a mover
    */

	 // Registro de estados
	 reg	[3:0]	state;

	// Definir nombre y valor de estados
	parameter S0 = 0, S1 = 1, S2 = 2, S3 = 3, S4 = 4, S5 = 5, S6 = 6, S7=7;

    /* Dependiendo el estado actual se obtiene el valor del duty cycle
       y el incremento o decremento de cada uno de los registros duty para cada servo
       Así mismo, si se habilita el reset, los registros se limpian
       Debido a la posición opuesta de los pares de servos, los registros correspondientes
       deben incrementar y decrementar el valor de duty respectivamente según el servo que controlen
    */
    // Declarar el parámetro paso con el cual se aumenta o dimunuye el valor del paso del servo
    parameter paso = 10; // Entre más grande, más grados se mueve, entre más chico, menos, considerar retardo de cambio
	 always@(posedge delay_out, posedge rst_in)
	 begin
		if (rst_in)
		  begin
            duty_reg <= 16'b0000000110010000;
            duty_reg2 <= 16'b0000000110010000;
            duty_reg3 <= 16'b0000000110010000;
            duty_reg4 <= 16'b0000100101100000; // era b0000000110010000
            duty_reg5 <= 16'b0000100101100000;
            duty_reg6 <= 16'b0000000110010000; // era b0000100101100000
            duty_reg7 <= 16'b0000100101100000;
            duty_reg8 <= 16'b0000100101100000;
            duty_flag <= 1'b0;
            duty_flag2 <= 1'b0;
            duty_flag3 <= 1'b0;
            duty_flag4 <= 1'b0;
            duty_flag5 <= 1'b0;
            duty_flag6 <= 1'b0;
            duty_flag7 <= 1'b0;
            duty_flag8 <= 1'b0;
		  end
        else
        begin
            case (state)
                S0: // Para control de servos 1 y 5 hacia adelante
                begin
                    if (duty_reg == 1080)
                        duty_flag <= 1'b1;
                    else
                    begin
                        duty_reg <= duty_reg + paso; 
                        duty_reg3 <= duty_reg3 + paso;
                        
                    end
                end
                S1: // Para control de servos 2 y 6 hacia adelante
                begin
                    if (duty_reg2 == 640)
                        duty_flag2 <= 1'b1;
                    else
                    begin
                        duty_reg2 <= duty_reg2 + paso;
                        duty_reg4 <= duty_reg4 - paso; // era +
                        
                    end
                    
                end
                S2: // Para control de servos 3 y 7 hacia adelante
                begin
                    if (duty_reg5 == 1720)
                        duty_flag3 <= 1'b1;
                    else
                    begin
                        duty_reg5 <= duty_reg5 - paso;
                        duty_reg7 <= duty_reg7 - paso;
                    end
                end
                S3: // Para control de servos 4 y 8 hacia adelante
                begin
                    if (duty_reg8 == 2160)
                        duty_flag <= 1'b0;
                    else
                    begin
                        
                        duty_reg6 <= duty_reg6 + paso; // era -
                        duty_reg8 <= duty_reg8 - paso;
                    end
                    
                end
                S4: // Para control de servos 1 y 5 a su posición anterior
                begin
                    if (duty_reg == 400)
                        duty_flag2 <= 1'b0;
                    else
                    begin
                        duty_reg <= duty_reg - paso;
                        duty_reg5 <= duty_reg5 + paso;
                        duty_reg3 <= duty_reg3 - paso; 
                        duty_reg7 <= duty_reg7 + paso;
                    end
                end
                S5: // Para control de servos 2 y 6 a su posición anterior
                begin
                    if (duty_reg2 == 400)
                        duty_flag3 <= 1'b0;
                    else
                    begin
                        duty_reg2 <= duty_reg2 - paso;
                        duty_reg6 <= duty_reg6 - paso; // era +
                        duty_reg4 <= duty_reg4 + paso; // era -
                        duty_reg8 <= duty_reg8 + paso;
                    end
                end
//                S6: // Para control de servos 3 y 7 a su posicion anterior
//                begin
//                    if (duty_reg3 == 400)
//                        duty_flag3 <= 1'b0;
//                    else
//                    begin
//                        duty_reg3 <= duty_reg3 - paso; 
//                        duty_reg7 <= duty_reg7 + paso;
//                    end
//                end
//                S7: // Para control de servos 4 y 8 a su posición anterior
//                begin
//                    if (duty_reg4 == 2400)
//                        duty_flag4 <= 1'b0;
//                    else
//                    begin
//                        duty_reg4 <= duty_reg4 + paso; // era -
//                        duty_reg8 <= duty_reg8 + paso;
//                    end
//				end
            endcase
        end
	 end
	 
	/* Determinar el estado siguiente
       en todos los casos, si se cumple que la bandera correspondiente
       cambia de valor, se avanza al siguiente estado. La bandera indica para cada uno de los registros
       de duty que se ha llegado a la posición esperada y por lo tanto debe avanzar al siguiente estado
       para mover el siguiente servo a la posición correspondiente.
    */
	always @ (posedge delay_out or posedge rst_in) begin
		if (rst_in)
			state <= S0;
		else
			case (state)
				S0:
                begin
                    if(duty_flag)
                        state <= S1;
                    else
                        state <= S0;
				end
				S1:
				begin
                    if(duty_flag2)
                        state <= S2;
                    else
                        state <= S1;
				end
				S2:
				begin
                    if(duty_flag3)
                        state <= S3;
                    else
                        state <= S2;
				end
				S3:
				begin
                    if(!duty_flag)
                        state <= S4;
                    else
                        state <= S3;
				end
                S4:
                begin
                    if(!duty_flag2)
                        state <= S5;
                    else
                        state <= S4;
				end
				S5:
				begin
                    if(!duty_flag3)
                        state <= S0;
                    else
                        state <= S5;
				end
//				S6:
//				begin
//                    if(duty_flag3)
//                        state <= S7;
//                    else
//                        state <= S6;
//				end
//				S7:
//				begin
//                    if(duty_flag4)
//                        state <= S0;
//                    else
//                        state <= S7;
//				end
			endcase
	end


endmodule

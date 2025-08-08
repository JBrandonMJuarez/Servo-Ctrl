module PWM(
	input       		div_in,
	input       		rst_in,
	input					clk_in,
	input   	[15:0]	duty_in,
	input					wr_in,
	output  reg 		d_out
	
);

	reg [15:0]	counter;
	reg [15:0]	duty_reg;
	/*
	Un ciclo de la salida del divisor de frecuencia equivale a 1us,
	para obtener el periodo de la señal PWM a 20ms se obtiene de contar 20,000
	ciclos. Un contador con 16 bits para obtener el period de 20ms a 1Mhz debe detener
	su cuenta en 0100111000011111
	El offset (valor inicial del duty cycle) debe de ser de 0.5ms,
	esto para el contador a 1MHz es 5000, en binario es 0000000111110100
	*/
	 always @(posedge div_in, posedge rst_in)
	 begin
		if (rst_in)
		begin
			counter <= 16'b0000000000000000;
			d_out <= 1'b1;
		end
		else
			if (clk_in)
				if (counter ==16'b0100111000011111)
				begin
					d_out <= 1'b1;
					counter <= 16'b0000000000000000;
				end
				else
					if (counter == duty_reg)
					begin
						d_out <= 1'b0;
						counter <= counter + 1'b1;
					end
					else
						counter <= counter + 1'b1;
	 end

     /* Este segmento permite cargar el valor de entrada para el ciclo de trabajo esperado
        con el cual se va a variar el ancho del pulso del PWM
    */
        
	 always @(posedge div_in, posedge rst_in)
	 begin
		if(rst_in)
			duty_reg <= 16'b0000000000000000;
		else
			if (wr_in)
				duty_reg <= duty_in;
	 end
endmodule